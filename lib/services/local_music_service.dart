import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audiotags/audiotags.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'song_search_index.dart';

/// A problem while reading the chosen local music folder.
class LocalMusicException implements Exception {
  final String message;
  const LocalMusicException(this.message);

  @override
  String toString() => message;
}

/// The tags of one local audio file.
class LocalTrackInfo {
  final String? title;
  final String? artist;
  final String? album;
  final Uint8List? picture;
  final int? durationSeconds;

  const LocalTrackInfo({
    this.title,
    this.artist,
    this.album,
    this.picture,
    this.durationSeconds,
  });
}

/// Reads the tags of one local audio file. Returns null when there are none.
typedef LocalTagReader = Future<LocalTrackInfo?> Function(String path);

const Set<String> supportedLocalAudioExtensions = {
  'mp3',
  'm4a',
  'aac',
  'flac',
  'ogg',
  'oga',
  'opus',
  'wav',
  'webm',
  'mp4',
  'mka',
};

/// Reads tags with the audiotags package.
Future<LocalTrackInfo?> readAudioTags(String path) async {
  final tag = await AudioTags.read(path);
  if (tag == null) return null;
  Uint8List? picture;
  if (tag.pictures.isNotEmpty && tag.pictures.first.bytes.isNotEmpty) {
    picture = tag.pictures.first.bytes;
  }
  final duration = tag.duration;
  return LocalTrackInfo(
    title: tag.title,
    artist: tag.trackArtist,
    album: tag.album,
    picture: picture,
    durationSeconds: duration != null && duration > 0 ? duration : null,
  );
}

/// Finds, tags and stores songs from a folder on the device.
class LocalMusicService extends ChangeNotifier {
  LocalMusicService._(
    this._box,
    this._tagReader,
    this._artDirectory,
    this._watchDebounce,
  );

  final Box _box;
  final LocalTagReader _tagReader;
  final Directory? _artDirectory;
  final Duration _watchDebounce;
  bool _scanning = false;
  bool _autoRefresh = false;
  bool _disposed = false;
  bool _rescanPending = false;
  int _scanGeneration = 0;
  _ScanRequest? _queuedScan;
  final SongSearchIndex _songSearchIndex = SongSearchIndex();

  /// Replaces the folder scan body in tests that need to simulate failure.
  @visibleForTesting
  Future<int> Function(String folder)? debugScanFolderOnce;
  String? _watchedFolder;
  StreamSubscription<FileSystemEvent>? _watchSubscription;
  Timer? _refreshTimer;

  static Future<LocalMusicService> create({
    LocalTagReader? tagReader,
    Directory? artDirectory,
    Duration watchDebounce = const Duration(seconds: 2),
  }) async {
    final box = await Hive.openBox('LOCAL_MUSIC');
    Directory? artDir = artDirectory;
    if (artDir == null) {
      try {
        final support = await getApplicationSupportDirectory();
        artDir = Directory(p.join(support.path, 'local_art'));
      } catch (_) {
        artDir = null;
      }
    }
    return LocalMusicService._(
      box,
      tagReader ?? readAudioTags,
      artDir,
      watchDebounce,
    );
  }

  bool get isScanning => _scanning;

  bool get _canUseBox => !_disposed && _box.isOpen;

  /// Songs whose title, artist or album contains [query], in the same order.
  /// A blank query returns every song.
  static List<Map<String, dynamic>> filterSongs(
    List<Map<String, dynamic>> songs,
    String query,
  ) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return songs;
    return songs.where((song) {
      for (final key in const ['title', 'artist', 'albumName', 'subtitle']) {
        if ((song[key]?.toString() ?? '').toLowerCase().contains(term)) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  String? get folderPath {
    if (!_canUseBox) return null;
    final value = _box.get('folderPath');
    return value is String && value.isNotEmpty ? value : null;
  }

  List<Map<String, dynamic>> get songs {
    if (!_canUseBox) return const [];
    final raw = _box.get('songs');
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((song) => Map<String, dynamic>.from(song))
        .toList();
  }

  /// Searches the local library with cached searchable text.
  List<Map<String, dynamic>> searchSongs(String query, {int limit = 25}) {
    if (!_canUseBox) return const [];
    if (query.trim().isEmpty || limit <= 0) return const [];
    if (!_songSearchIndex.isLoaded) {
      final raw = _box.get('songs');
      _songSearchIndex.rebuild(raw is List ? raw.whereType<Map>() : const []);
    }
    return _songSearchIndex.search(query, limit: limit);
  }

  /// Songs whose files are missing but whose metadata is still cached.
  List<Map<String, dynamic>> get missingSongs {
    final index = _readIndex('missingIndex');
    final result = <Map<String, dynamic>>[];
    for (final entry in index.values) {
      final song = entry['song'];
      if (song is Map) result.add(Map<String, dynamic>.from(song));
    }
    return result;
  }

  /// Removes cached missing songs for [paths] and their unused cover art.
  Future<void> removeMissingSongs(Iterable<String> paths) async {
    if (!_canUseBox) return;
    final targets = paths
        .map((path) => path.trim())
        .where((path) => path.isNotEmpty)
        .map(p.normalize)
        .toSet();
    if (targets.isEmpty) return;
    final index = _readIndex('missingIndex');
    var changed = false;
    index.removeWhere((key, entry) {
      final song = entry['song'];
      final songPath = song is Map ? (song['filePath']?.toString() ?? '') : '';
      final match =
          targets.contains(p.normalize(key)) ||
          targets.contains(p.normalize(songPath));
      if (match) changed = true;
      return match;
    });
    if (!changed) return;
    await _box.put('missingIndex', index);
    await _deleteUnusedArt(songs, _missingSongMaps(index));
    notifyListeners();
  }

  Iterable<Map<String, dynamic>> _missingSongMaps(
    Map<String, Map<String, dynamic>> index,
  ) sync* {
    for (final entry in index.values) {
      final song = entry['song'];
      if (song is Map) yield Map<String, dynamic>.from(song);
    }
  }

  /// Scans [folder] and its subfolders for audio files and reads their tags.
  /// Stores the folder and its songs, and returns the song count.
  ///
  /// A scan of the same folder reuses saved songs for unchanged files.
  /// Changed or new files are read again. Removed files leave the song list.
  /// A folder chosen during a scan is queued and run after the current scan.
  Future<int> scanFolder(String folder) async {
    final directory = Directory(folder);
    if (!await directory.exists()) {
      throw const LocalMusicException('This folder does not exist.');
    }
    if (_disposed) return songs.length;
    final request = _ScanRequest(folder);
    if (_scanning) {
      final previous = _queuedScan;
      if (previous != null && !previous.completer.isCompleted) {
        // A newer folder superseded this queued request. Do not leave its
        // caller waiting forever.
        previous.completer.complete(songs.length);
      }
      _queuedScan = request;
      return request.completer.future;
    }

    _scanning = true;
    notifyListeners();
    var current = request;
    int? firstResult;
    Object? firstFailure;
    StackTrace? firstFailureStack;
    try {
      while (true) {
        try {
          final count =
              await (debugScanFolderOnce?.call(current.folder) ??
                  _scanFolderOnce(current.folder));
          firstResult ??= count;
          if (!current.completer.isCompleted) {
            current.completer.complete(count);
          }
        } catch (e, s) {
          if (identical(current, request)) {
            firstFailure = e;
            firstFailureStack = s;
          } else if (!current.completer.isCompleted) {
            current.completer.completeError(e, s);
          }
        }
        final next = _queuedScan;
        _queuedScan = null;
        if (next == null || _disposed) break;
        current = next;
      }
      if (firstFailure != null) {
        Error.throwWithStackTrace(
          firstFailure,
          firstFailureStack ?? StackTrace.current,
        );
      }
      return firstResult ?? songs.length;
    } finally {
      final pending = _queuedScan;
      _queuedScan = null;
      if (pending != null && !pending.completer.isCompleted) {
        pending.completer.complete(songs.length);
      }
      _scanning = false;
      if (!_disposed) notifyListeners();
      if (_rescanPending && !_disposed) {
        _rescanPending = false;
        unawaited(refreshFolder());
      }
    }
  }

  Future<int> _scanFolderOnce(String folder) async {
    final generation = ++_scanGeneration;
    final directory = Directory(folder);
    final files = await _findAudioFiles(directory);
    final sameFolder = folderPath == folder;
    final previousIndex = sameFolder
        ? _readIndex('fileIndex')
        : <String, Map<String, dynamic>>{};
    final previousMissing = sameFolder
        ? _readIndex('missingIndex')
        : <String, Map<String, dynamic>>{};
    final nextIndex = <String, Map<String, dynamic>>{};
    final nextMissing = Map<String, Map<String, dynamic>>.from(previousMissing);
    final foundKeys = <String>{};
    final songs = <Map<String, dynamic>>[];

    for (final file in files) {
      final key = p.normalize(file.path);
      foundKeys.add(key);
      FileStat? stat;
      try {
        stat = await file.stat();
      } on FileSystemException {
        stat = null;
      }
      final old = previousIndex[key];
      if (stat == null && old != null && old['song'] is Map) {
        // The file is listed but cannot be read for a moment. Keep its data.
        nextIndex[key] = Map<String, dynamic>.from(old);
        nextMissing.remove(key);
        songs.add(Map<String, dynamic>.from(old['song'] as Map));
        continue;
      }
      final modifiedMs = stat?.modified.millisecondsSinceEpoch ?? 0;
      final size = stat?.size ?? 0;
      final sameFile = stat != null && _entryMatches(old, modifiedMs, size);
      if (sameFile) {
        nextIndex[key] = Map<String, dynamic>.from(old!);
        nextMissing.remove(key);
        songs.add(Map<String, dynamic>.from(old['song'] as Map));
        continue;
      }
      final cachedMissing = previousMissing[key];
      if (stat == null &&
          cachedMissing != null &&
          cachedMissing['song'] is Map) {
        // The returning file cannot be read for a moment. Keep its cached
        // data and cover art instead of reading its tags again.
        final song = Map<String, dynamic>.from(cachedMissing['song'] as Map);
        nextIndex[key] = <String, dynamic>{
          'modifiedMs': cachedMissing['modifiedMs'] ?? 0,
          'size': cachedMissing['size'] ?? 0,
          'song': song,
        };
        nextMissing.remove(key);
        songs.add(song);
        continue;
      }
      if (stat != null &&
          cachedMissing != null &&
          _entryMatches(cachedMissing, modifiedMs, size) &&
          cachedMissing['song'] is Map) {
        // The file returned with the same size and modified time.
        final entry = <String, dynamic>{
          'modifiedMs': modifiedMs,
          'size': size,
          'song': Map<String, dynamic>.from(cachedMissing['song'] as Map),
        };
        nextIndex[key] = entry;
        nextMissing.remove(key);
        songs.add(Map<String, dynamic>.from(entry['song'] as Map));
        continue;
      }
      if (generation != _scanGeneration) {
        return this.songs.length;
      }
      final song = await _songFromFile(file, generation);
      nextIndex[key] = <String, dynamic>{
        'modifiedMs': modifiedMs,
        'size': size,
        'song': song,
      };
      nextMissing.remove(key);
      songs.add(song);
    }

    // Keep metadata and cover art for files that disappeared for a short
    // time, but remove them from the active song list.
    final missingAt = DateTime.now().millisecondsSinceEpoch;
    for (final entry in previousIndex.entries) {
      if (foundKeys.contains(entry.key)) continue;
      final oldSong = entry.value['song'];
      if (oldSong is! Map) continue;
      final cachedSong = Map<String, dynamic>.from(oldSong);
      nextMissing[entry.key] = <String, dynamic>{
        'modifiedMs': entry.value['modifiedMs'] ?? 0,
        'size': entry.value['size'] ?? 0,
        'song': cachedSong,
        'missingAt': missingAt,
      };
    }
    _pruneMissing(nextMissing);

    songs.sort((a, b) {
      final titleA = (a['title']?.toString() ?? '').toLowerCase();
      final titleB = (b['title']?.toString() ?? '').toLowerCase();
      final byTitle = titleA.compareTo(titleB);
      if (byTitle != 0) return byTitle;
      return (a['filePath']?.toString() ?? '').compareTo(
        b['filePath']?.toString() ?? '',
      );
    });
    if (_disposed || !_box.isOpen || generation != _scanGeneration) {
      return this.songs.length;
    }
    // Write the scan as one group. If clearFolder runs now, its generation
    // change stops this scan; if it runs after this call, its deletes are
    // queued after the group and win.
    await _box.putAll({
      'folderPath': folder,
      'songs': songs,
      'fileIndex': nextIndex,
      'missingIndex': nextMissing,
    });
    _songSearchIndex.clear();
    if (generation != _scanGeneration || _disposed) return this.songs.length;
    await _deleteUnusedArt(songs, _missingSongMaps(nextMissing));
    if (_autoRefresh && !_disposed && generation == _scanGeneration) {
      _watchFolder(folder);
    }
    return songs.length;
  }

  Map<String, Map<String, dynamic>> _readIndex(String key) {
    if (!_canUseBox) return {};
    final raw = _box.get(key);
    if (raw is! Map) return {};
    final result = <String, Map<String, dynamic>>{};
    for (final entry in raw.entries) {
      if (entry.value is! Map) continue;
      result[entry.key.toString()] = Map<String, dynamic>.from(
        entry.value as Map,
      );
    }
    return result;
  }

  bool _entryMatches(Map<String, dynamic>? entry, int modifiedMs, int size) {
    return entry != null &&
        entry['modifiedMs'] == modifiedMs &&
        entry['size'] == size &&
        entry['song'] is Map;
  }

  void _pruneMissing(Map<String, Map<String, dynamic>> missing) {
    const maxMissing = 500;
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;
    missing.removeWhere(
      (_, value) => (value['missingAt'] as num? ?? 0).toInt() < cutoff,
    );
    if (missing.length <= maxMissing) return;
    final entries = missing.entries.toList()
      ..sort(
        (a, b) => ((a.value['missingAt'] as num? ?? 0)).compareTo(
          (b.value['missingAt'] as num? ?? 0),
        ),
      );
    for (final entry in entries.take(missing.length - maxMissing)) {
      missing.remove(entry.key);
    }
  }

  /// Rescans the saved folder and watches it for changes until [dispose].
  Future<void> startAutoRefresh() async {
    if (_disposed) return;
    _autoRefresh = true;
    final folder = folderPath;
    if (folder != null && folder.isNotEmpty) _watchFolder(folder);
    await refreshFolder();
  }

  /// Rescans the saved folder, but keeps the old songs when the scan fails.
  Future<int> refreshFolder() async {
    if (_disposed || !_box.isOpen) return songs.length;
    final folder = folderPath;
    if (folder == null || folder.isEmpty) return songs.length;
    if (_scanning) {
      _rescanPending = true;
      return songs.length;
    }
    try {
      return await scanFolder(folder);
    } on LocalMusicException {
      return songs.length;
    } catch (_) {
      return songs.length;
    }
  }

  void _watchFolder(String folder) {
    if (_disposed) return;
    if (_watchedFolder == folder && _watchSubscription != null) return;
    _watchSubscription?.cancel();
    _watchSubscription = null;
    _watchedFolder = folder;
    try {
      _watchSubscription = Directory(
        folder,
      ).watch(recursive: true).listen(_onFolderEvent, onError: (_) {});
    } catch (_) {
      _watchSubscription = null;
    }
  }

  void _onFolderEvent(FileSystemEvent event) {
    if (_disposed) return;
    _refreshTimer?.cancel();
    _refreshTimer = Timer(_watchDebounce, () {
      if (_disposed || !_autoRefresh) return;
      unawaited(refreshFolder());
    });
  }

  void _stopWatching() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _watchSubscription?.cancel();
    _watchSubscription = null;
    _watchedFolder = null;
  }

  /// Removes the chosen folder, its songs and its cover images.
  Future<void> clearFolder() async {
    if (_disposed || !_box.isOpen) return;
    // Invalidate any running or queued scan before it can write old data back.
    _scanGeneration++;
    final pending = _queuedScan;
    _queuedScan = null;
    if (pending != null && !pending.completer.isCompleted) {
      pending.completer.complete(0);
    }
    _stopWatching();
    _rescanPending = false;
    await _box.delete('folderPath');
    await _box.delete('songs');
    await _box.delete('fileIndex');
    await _box.delete('missingIndex');
    _songSearchIndex.clear();
    await _deleteUnusedArt(const []);
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _scanGeneration++;
    final pending = _queuedScan;
    _queuedScan = null;
    if (pending != null && !pending.completer.isCompleted) {
      pending.completer.complete(0);
    }
    _rescanPending = false;
    _autoRefresh = false;
    _stopWatching();
    super.dispose();
  }

  Future<List<File>> _findAudioFiles(Directory root) async {
    final files = <File>[];
    try {
      await for (final entity in root.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final relative = p.relative(entity.path, from: root.path);
        final segments = p.split(relative);
        if (segments.any((segment) => segment.startsWith('.'))) continue;
        final extension = p.extension(entity.path).replaceFirst('.', '');
        if (!supportedLocalAudioExtensions.contains(extension.toLowerCase())) {
          continue;
        }
        files.add(entity);
      }
    } on FileSystemException {
      // Do not replace the saved library with a partial or failed listing.
      throw const LocalMusicException('Could not read this folder.');
    }
    return files;
  }

  Future<Map<String, dynamic>> _songFromFile(File file, int generation) async {
    LocalTrackInfo? info;
    try {
      info = await _tagReader(file.path);
    } catch (_) {
      info = null;
    }
    final title = _clean(info?.title) ?? p.basenameWithoutExtension(file.path);
    final artist = _clean(info?.artist) ?? '';
    final album = _clean(info?.album) ?? '';
    final subtitle = [
      artist,
      album,
    ].where((part) => part.isNotEmpty).join(' • ');
    final artPath = await _saveArt(
      file.path,
      info?.picture,
      generation: generation,
    );
    final id = sha1.convert(utf8.encode(file.path)).toString();
    return <String, dynamic>{
      'videoId': 'local:$id',
      'local': true,
      'filePath': file.path,
      'title': title,
      if (artist.isNotEmpty) 'artist': artist,
      if (album.isNotEmpty) 'albumName': album,
      'subtitle': subtitle.isEmpty ? 'Unknown artist' : subtitle,
      'duration_seconds': ?info?.durationSeconds,
      'localArtPath': ?artPath,
    };
  }

  String? _clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Deletes saved cover images that are not used by any song in [songs] or
  /// in the cached missing song list.
  Future<void> _deleteUnusedArt(
    List<Map<String, dynamic>> songs, [
    Iterable<Map<String, dynamic>> missingSongs = const [],
  ]) async {
    final artDir = _artDirectory;
    if (artDir == null) return;
    try {
      if (!await artDir.exists()) return;
      final keep = <String>{
        for (final song in songs)
          if ((song['localArtPath']?.toString() ?? '').isNotEmpty)
            p.normalize(song['localArtPath'].toString()),
        for (final song in missingSongs)
          if ((song['localArtPath']?.toString() ?? '').isNotEmpty)
            p.normalize(song['localArtPath'].toString()),
      };
      await for (final entity in artDir.list(followLinks: false)) {
        if (entity is! File) continue;
        if (p.extension(entity.path).toLowerCase() != '.img') continue;
        if (keep.contains(p.normalize(entity.path))) continue;
        try {
          await entity.delete();
        } catch (_) {
          // Keep going when one image cannot be deleted.
        }
      }
    } catch (_) {
      // Cleanup is best effort and must not fail a scan.
    }
  }

  Future<String?> _saveArt(
    String filePath,
    Uint8List? picture, {
    int? generation,
  }) async {
    final artDir = _artDirectory;
    if (picture == null || picture.isEmpty || artDir == null) return null;
    if (generation != null && generation != _scanGeneration) return null;
    try {
      await artDir.create(recursive: true);
      if (generation != null && generation != _scanGeneration) return null;
      final name = sha1.convert(utf8.encode(filePath)).toString();
      final artFile = File(p.join(artDir.path, '$name.img'));
      await artFile.writeAsBytes(picture, flush: true);
      return artFile.path;
    } catch (_) {
      return null;
    }
  }
}

class _ScanRequest {
  final String folder;
  final Completer<int> completer = Completer<int>();

  _ScanRequest(this.folder);
}
