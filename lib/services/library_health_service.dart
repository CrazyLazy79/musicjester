import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/utils/song_source.dart';

typedef LibraryFileExists = Future<bool> Function(String path);

/// A local song whose file is no longer on the device.
class MissingLocalFile {
  final Map<String, dynamic> song;
  final String path;
  final bool isCached;

  const MissingLocalFile({
    required this.song,
    required this.path,
    this.isCached = false,
  });

  String get title => song['title']?.toString() ?? 'Unknown title';
}

/// A download entry that cannot be played: its file is gone or it failed.
class BrokenDownload {
  final String key;
  final Map<String, dynamic> song;
  final String path;
  final String status;

  const BrokenDownload({
    required this.key,
    required this.song,
    required this.path,
    required this.status,
  });

  bool get isFailed => status == 'FAILED';

  bool get isRetryable =>
      DownloadManager.isRetryableStatus(status) || status == 'DOWNLOADED';

  String get title => song['title']?.toString() ?? 'Unknown title';

  String get reason => isFailed ? 'Download failed.' : 'File is missing.';
}

/// One song inside a playlist that points to a missing file.
class PlaylistMissingSong {
  final Map<String, dynamic> song;
  final String reason;

  const PlaylistMissingSong({required this.song, required this.reason});

  String get title => song['title']?.toString() ?? 'Unknown title';

  String get key => LibraryHealthService.songIdentityKey(song);
}

/// A playlist that has one or more songs with missing files.
class PlaylistMissingSongs {
  final String playlistId;
  final String title;
  final List<PlaylistMissingSong> missing;

  const PlaylistMissingSongs({
    required this.playlistId,
    required this.title,
    required this.missing,
  });

  int get count => missing.length;
}

/// One occurrence of a song in the duplicate check.
class DuplicateSongEntry {
  final String source;
  final Map<String, dynamic> song;
  final String path;
  final String? videoId;
  final String? downloadKey;

  const DuplicateSongEntry({
    required this.source,
    required this.song,
    this.path = '',
    this.videoId,
    this.downloadKey,
  });

  bool get isDownload => downloadKey != null;
}

/// Songs that appear more than once in local files or downloads.
class DuplicateSongGroup {
  final String key;
  final String title;
  final String artist;
  final List<DuplicateSongEntry> entries;

  const DuplicateSongGroup({
    required this.key,
    required this.title,
    required this.artist,
    required this.entries,
  });

  /// Download keys that can be removed while one copy stays available.
  ///
  /// Local copies are kept first. If every copy is a download, the first one
  /// is kept.
  List<String> get downloadKeysToRemove {
    final entriesWithDownload = entries
        .where((entry) => entry.isDownload)
        .toList();
    if (entriesWithDownload.isEmpty) return const [];
    final hasLocal = entries.any((entry) => !entry.isDownload);
    final removable = <String>[];
    if (hasLocal) {
      for (final entry in entriesWithDownload) {
        final key = entry.downloadKey;
        if (key != null && key.isNotEmpty) removable.add(key);
      }
    } else {
      for (final entry in entriesWithDownload.skip(1)) {
        final key = entry.downloadKey;
        if (key != null && key.isNotEmpty) removable.add(key);
      }
    }
    return removable;
  }
}

/// All problems found by one library health check.
class LibraryHealthReport {
  final List<MissingLocalFile> missingLocalFiles;
  final List<DuplicateSongGroup> duplicateGroups;
  final List<BrokenDownload> brokenDownloads;
  final List<PlaylistMissingSongs> playlistsWithMissingSongs;

  const LibraryHealthReport({
    required this.missingLocalFiles,
    required this.duplicateGroups,
    required this.brokenDownloads,
    required this.playlistsWithMissingSongs,
  });

  bool get isHealthy =>
      missingLocalFiles.isEmpty &&
      duplicateGroups.isEmpty &&
      brokenDownloads.isEmpty &&
      playlistsWithMissingSongs.isEmpty;

  int get totalIssues =>
      missingLocalFiles.length +
      duplicateGroups.length +
      brokenDownloads.length +
      playlistsWithMissingSongs.fold(0, (sum, item) => sum + item.count);
}

/// Checks local files, downloads and playlists for common library problems.
class LibraryHealthService {
  LibraryHealthService({
    required this.localSongs,
    this.missingLocalSongs = const [],
    required this.downloads,
    required this.playlists,
    this.fileExists = _defaultFileExists,
  });

  final List<Map<String, dynamic>> localSongs;
  final List<Map<String, dynamic>> missingLocalSongs;
  final List<Map<String, dynamic>> downloads;
  final Map playlists;
  final LibraryFileExists fileExists;

  /// Reads the current library data from the app services.
  factory LibraryHealthService.fromApp() {
    final local = GetIt.I<LocalMusicService>();
    final downloadManager = GetIt.I<DownloadManager>();
    final library = GetIt.I<LibraryService>();
    final rawDownloads = downloadManager.downloadsNotifier.value
        .whereType<Map>()
        .map((song) => Map<String, dynamic>.from(song))
        .toList();
    return LibraryHealthService(
      localSongs: local.songs,
      missingLocalSongs: local.missingSongs,
      downloads: rawDownloads,
      playlists: library.playlists,
    );
  }

  static Future<bool> _defaultFileExists(String path) => File(path).exists();

  Future<LibraryHealthReport> check() async {
    final cache = <String, Future<bool>>{};
    Future<bool> exists(String path) {
      final clean = path.trim();
      if (clean.isEmpty) return Future<bool>.value(false);
      return cache.putIfAbsent(clean, () => fileExists(clean));
    }

    final localIds = <String>{
      for (final song in localSongs)
        if ((song['videoId']?.toString() ?? '').isNotEmpty)
          song['videoId'].toString(),
    };

    final missingLocalFiles = <MissingLocalFile>[];
    final missingLocalPaths = <String>{};
    for (final song in localSongs) {
      final path = song['filePath']?.toString() ?? '';
      if (!await exists(path)) {
        missingLocalFiles.add(MissingLocalFile(song: song, path: path));
        if (path.trim().isNotEmpty) missingLocalPaths.add(path.trim());
      }
    }
    for (final song in missingLocalSongs) {
      final path = song['filePath']?.toString() ?? '';
      if (path.trim().isNotEmpty && missingLocalPaths.contains(path.trim())) {
        continue;
      }
      // The file may be back before the local folder is scanned again.
      if (path.trim().isNotEmpty && await exists(path)) continue;
      missingLocalFiles.add(
        MissingLocalFile(song: song, path: path, isCached: true),
      );
      if (path.trim().isNotEmpty) missingLocalPaths.add(path.trim());
    }

    final brokenDownloads = <BrokenDownload>[];
    final downloadByVideoId = <String, Map<String, dynamic>>{};
    for (final song in downloads) {
      final videoId = song['videoId']?.toString() ?? '';
      if (videoId.isNotEmpty) downloadByVideoId[videoId] = song;
      final status = song['status']?.toString() ?? '';
      final path = song['path']?.toString() ?? '';
      if (status == 'DOWNLOADED' && !await exists(path)) {
        brokenDownloads.add(
          BrokenDownload(key: videoId, song: song, path: path, status: status),
        );
      } else if (DownloadManager.isRetryableStatus(status)) {
        brokenDownloads.add(
          BrokenDownload(key: videoId, song: song, path: path, status: status),
        );
      }
    }

    final playlistsWithMissingSongs = <PlaylistMissingSongs>[];
    for (final entry in playlists.entries) {
      final playlist = entry.value;
      if (playlist is! Map) continue;
      final songs = playlist['songs'];
      if (songs is! List) continue;
      final missing = <PlaylistMissingSong>[];
      for (final raw in songs) {
        if (raw is! Map) continue;
        final song = Map<String, dynamic>.from(raw);
        final reason = await _missingPlaylistSongReason(
          song,
          exists: exists,
          localIds: localIds,
          downloadByVideoId: downloadByVideoId,
        );
        if (reason != null) {
          missing.add(PlaylistMissingSong(song: song, reason: reason));
        }
      }
      if (missing.isNotEmpty) {
        playlistsWithMissingSongs.add(
          PlaylistMissingSongs(
            playlistId: entry.key.toString(),
            title: playlist['title']?.toString() ?? 'Playlist',
            missing: missing,
          ),
        );
      }
    }

    final duplicateGroups = <DuplicateSongGroup>[];
    final groups = <String, List<DuplicateSongEntry>>{};
    for (final song in localSongs) {
      final key = _duplicateKey(song);
      if (key == null) continue;
      groups
          .putIfAbsent(key, () => [])
          .add(
            DuplicateSongEntry(
              source: 'Local files',
              song: song,
              path: song['filePath']?.toString() ?? '',
              videoId: song['videoId']?.toString(),
            ),
          );
    }
    for (final song in downloads) {
      if (song['status'] != 'DOWNLOADED') continue;
      final key = _duplicateKey(song);
      if (key == null) continue;
      final videoId = song['videoId']?.toString();
      groups
          .putIfAbsent(key, () => [])
          .add(
            DuplicateSongEntry(
              source: 'Downloads',
              song: song,
              path: song['path']?.toString() ?? '',
              videoId: videoId,
              downloadKey: videoId,
            ),
          );
    }
    for (final entry in groups.entries) {
      if (entry.value.length < 2) continue;
      final first = entry.value.first.song;
      duplicateGroups.add(
        DuplicateSongGroup(
          key: entry.key,
          title: first['title']?.toString() ?? 'Unknown title',
          artist: _artistText(first),
          entries: entry.value,
        ),
      );
    }

    return LibraryHealthReport(
      missingLocalFiles: missingLocalFiles,
      duplicateGroups: duplicateGroups,
      brokenDownloads: brokenDownloads,
      playlistsWithMissingSongs: playlistsWithMissingSongs,
    );
  }

  Future<String?> _missingPlaylistSongReason(
    Map<String, dynamic> song, {
    required Future<bool> Function(String path) exists,
    required Set<String> localIds,
    required Map<String, Map<String, dynamic>> downloadByVideoId,
  }) async {
    final source = songSourceOf(song);
    final filePath = song['filePath']?.toString() ?? '';
    final path = song['path']?.toString() ?? '';
    if (filePath.isNotEmpty && !await exists(filePath)) {
      return 'Local file is missing.';
    }
    if (source == SongSource.local && filePath.isEmpty) {
      final id = song['videoId']?.toString() ?? '';
      if (id.isEmpty || !localIds.contains(id)) {
        return 'Local file is missing.';
      }
    }
    if (path.isNotEmpty) {
      if (!await exists(path)) return 'Downloaded file is missing.';
      return null;
    }
    final videoId = song['videoId']?.toString() ?? '';
    final download = downloadByVideoId[videoId];
    if (download != null && download['status'] == 'DOWNLOADED') {
      final downloadPath = download['path']?.toString() ?? '';
      if (!await exists(downloadPath)) return 'Downloaded file is missing.';
    }
    return null;
  }

  static String? _duplicateKey(Map<dynamic, dynamic> song) {
    final title = _normalize(song['title']);
    if (title.isNotEmpty) {
      return 'song:$title|${_normalize(_artistText(song))}';
    }
    final videoId = song['videoId']?.toString().trim() ?? '';
    if (videoId.isNotEmpty) return 'id:$videoId';
    final path = song['filePath']?.toString() ?? song['path']?.toString() ?? '';
    final cleanPath = _normalize(path.replaceAll('\\', '/'));
    if (cleanPath.isNotEmpty) return 'file:$cleanPath';
    return null;
  }

  static String _artistText(Map<dynamic, dynamic> song) {
    for (final key in const ['artist', 'artistName']) {
      final value = song[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    final artists = song['artists'];
    if (artists is List) {
      return artists
          .map((artist) => artist is Map ? artist['name'] : artist)
          .where((name) => name != null && name.toString().trim().isNotEmpty)
          .join(', ');
    }
    final subtitle = song['subtitle']?.toString() ?? '';
    if (subtitle.isNotEmpty) {
      return subtitle.split('•').first.trim();
    }
    return '';
  }

  static String _normalize(Object? value) {
    return (value?.toString() ?? '').trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
  }

  /// Stable identity for one playlist song entry.
  static String songIdentityKey(Map<dynamic, dynamic> song) {
    final videoId = song['videoId']?.toString() ?? '';
    if (videoId.isNotEmpty) return 'id:$videoId';
    final path = song['filePath']?.toString() ?? song['path']?.toString() ?? '';
    if (path.isNotEmpty) return 'path:${_normalize(path)}';
    return 'title:${_normalize(song['title'])}|${_normalize(_artistText(song))}';
  }

  /// Returns a copy of [playlist] without the song entries in [missingKeys].
  static Map<String, dynamic> playlistWithoutMissingSongs(
    Map playlist,
    Iterable<String> missingKeys,
  ) {
    final copy = Map<String, dynamic>.from(playlist);
    final keys = missingKeys.toSet();
    final songs = List<dynamic>.from(copy['songs'] as List? ?? const []);
    songs.removeWhere(
      (item) => item is Map && keys.contains(songIdentityKey(item)),
    );
    copy['songs'] = songs;
    return copy;
  }
}
