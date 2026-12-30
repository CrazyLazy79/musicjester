import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audiotags/audiotags.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

  const LocalTrackInfo({this.title, this.artist, this.album, this.picture});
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
  return LocalTrackInfo(
    title: tag.title,
    artist: tag.trackArtist,
    album: tag.album,
    picture: picture,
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
    final value = _box.get('folderPath');
    return value is String && value.isNotEmpty ? value : null;
  }

  List<Map<String, dynamic>> get songs {
    final raw = _box.get('songs');
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((song) => Map<String, dynamic>.from(song))
        .toList();
  }

  /// Scans [folder] and its subfolders for audio files and reads their tags.
  /// Stores the folder and its songs, and returns the song count.
  Future<int> scanFolder(String folder) async {
    final directory = Directory(folder);
    if (!await directory.exists()) {
      throw const LocalMusicException('This folder does not exist.');
    }
    if (_scanning) return songs.length;
    _scanning = true;
    notifyListeners();
    try {
      final files = await _findAudioFiles(directory);
      final songs = <Map<String, dynamic>>[];
      for (final file in files) {
        songs.add(await _songFromFile(file));
      }
      songs.sort((a, b) {
        final titleA = (a['title']?.toString() ?? '').toLowerCase();
        final titleB = (b['title']?.toString() ?? '').toLowerCase();
        final byTitle = titleA.compareTo(titleB);
        if (byTitle != 0) return byTitle;
        return (a['filePath']?.toString() ?? '').compareTo(
          b['filePath']?.toString() ?? '',
        );
      });
      await _box.put('folderPath', folder);
      await _box.put('songs', songs);
      await _deleteUnusedArt(songs);
      if (_autoRefresh) _watchFolder(folder);
      return songs.length;
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  /// Rescans the saved folder and watches it for changes until [dispose].
  Future<void> startAutoRefresh() async {
    _autoRefresh = true;
    final folder = folderPath;
    if (folder != null && folder.isNotEmpty) _watchFolder(folder);
    await refreshFolder();
  }

  /// Rescans the saved folder, but keeps the old songs when the scan fails.
  Future<int> refreshFolder() async {
    final folder = folderPath;
    if (folder == null || folder.isEmpty || _scanning) return songs.length;
    try {
      return await scanFolder(folder);
    } on LocalMusicException {
      return songs.length;
    } catch (_) {
      return songs.length;
    }
  }

  void _watchFolder(String folder) {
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
    _refreshTimer?.cancel();
    _refreshTimer = Timer(_watchDebounce, () {
      if (!_autoRefresh) return;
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
    _stopWatching();
    await _box.delete('folderPath');
    await _box.delete('songs');
    await _deleteUnusedArt(const []);
    notifyListeners();
  }

  @override
  void dispose() {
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
      // Keep the files found so far.
    }
    return files;
  }

  Future<Map<String, dynamic>> _songFromFile(File file) async {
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
    final artPath = await _saveArt(file.path, info?.picture);
    final id = sha1.convert(utf8.encode(file.path)).toString();
    return <String, dynamic>{
      'videoId': 'local:$id',
      'local': true,
      'filePath': file.path,
      'title': title,
      if (artist.isNotEmpty) 'artist': artist,
      if (album.isNotEmpty) 'albumName': album,
      'subtitle': subtitle.isEmpty ? 'Unknown artist' : subtitle,
      'localArtPath': ?artPath,
    };
  }

  String? _clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Deletes saved cover images that are not used by any song in [songs].
  Future<void> _deleteUnusedArt(List<Map<String, dynamic>> songs) async {
    final artDir = _artDirectory;
    if (artDir == null) return;
    try {
      if (!await artDir.exists()) return;
      final keep = <String>{
        for (final song in songs)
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

  Future<String?> _saveArt(String filePath, Uint8List? picture) async {
    final artDir = _artDirectory;
    if (picture == null || picture.isEmpty || artDir == null) return null;
    try {
      await artDir.create(recursive: true);
      final name = sha1.convert(utf8.encode(filePath)).toString();
      final artFile = File(p.join(artDir.path, '$name.img'));
      await artFile.writeAsBytes(picture, flush: true);
      return artFile.path;
    } catch (_) {
      return null;
    }
  }
}
