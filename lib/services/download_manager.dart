import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart';
import 'package:path/path.dart' as p;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:yt_music/ytmusic.dart';

import '../utils/local_cover_cache.dart';
import '../utils/song_identity.dart';
import 'app_logger.dart';
import 'download_utils.dart';
import 'file_storage.dart';
import 'local_music_service.dart';
import 'settings_manager.dart';
import 'favourites_manager.dart';
import 'song_search_index.dart';
import 'stream_client.dart';
import 'youtube_clients.dart';

export 'download_utils.dart' show DownloadCanceledException;

/// Where a copy of a song already exists.
enum DownloadDuplicateKind { downloads, localFiles, downloading }

/// An existing copy that stopped a new download.
class DownloadDuplicate {
  final DownloadDuplicateKind kind;
  final String path;
  final String? videoId;

  const DownloadDuplicate({required this.kind, this.path = '', this.videoId});
}

/// The result from one playlist download request.
class DownloadPlaylistResult {
  final int started;
  final List<DownloadDuplicate> skipped;

  const DownloadPlaylistResult({required this.started, required this.skipped});
}

class _IndexedCopy {
  final int order;
  final String id;
  final String? key;
  final String status;
  final String path;

  const _IndexedCopy({
    required this.order,
    required this.id,
    required this.key,
    required this.status,
    required this.path,
  });
}

class _CopyIndex {
  final Map<String, List<_IndexedCopy>> _byId = {};
  final Map<String, List<_IndexedCopy>> _byKey = {};

  void add(_IndexedCopy copy) {
    if (copy.id.isNotEmpty) {
      (_byId[copy.id] ??= []).add(copy);
    }
    final key = copy.key;
    if (key != null) {
      (_byKey[key] ??= []).add(copy);
    }
  }

  List<_IndexedCopy> matching(String id, String? key) {
    final byId = id.isEmpty ? null : _byId[id];
    final byKey = key == null ? null : _byKey[key];
    if (byId == null || byId.isEmpty) return byKey ?? const [];
    if (byKey == null || byKey.isEmpty) return byId;
    final result = <_IndexedCopy>[];
    var i = 0;
    var j = 0;
    while (i < byId.length && j < byKey.length) {
      if (byId[i].order < byKey[j].order) {
        result.add(byId[i++]);
      } else if (byKey[j].order < byId[i].order) {
        result.add(byKey[j++]);
      } else {
        result.add(byId[i++]);
        j++;
      }
    }
    while (i < byId.length) {
      result.add(byId[i++]);
    }
    while (j < byKey.length) {
      result.add(byKey[j++]);
    }
    return result;
  }
}

YoutubeExplode ytExplode = YoutubeExplode();

class DownloadManager {
  final Box _box;
  Client client = Client();
  ValueNotifier<List<Map>> downloadsNotifier = ValueNotifier([]);
  ValueNotifier<Map<String, Map>> playlistsNotifier = ValueNotifier({});
  final Map<String, ValueNotifier<double>> _activeDownloadProgress = {};
  static const String songsPlaylistId = 'SNGS';
  static const int maxConcurrentDownloads = 3; // Limit concurrent downloads
  final Queue<String> _activeDownloads =
      Queue<String>(); // Currently active downloads
  final Map<String, Object> _downloadTokens = {};
  final Map<String, Future<void>> _downloadRuns = {};
  final Map<String, Completer<void>> _downloadCancelSignals = {};
  final Map<String, AudioStreamClient> _activeStreamClients = {};
  final Set<String> _pausedDownloads = {};
  final Queue<Map> _downloadQueue = Queue<Map>(); // Queue for pending downloads
  final Map<String, String> _pendingDownloads = {};
  int _downloadEpoch = 0;
  _CopyIndex? _downloadCopyIndex;
  _CopyIndex? _localCopyIndex;
  LocalMusicService? _watchedLocalMusicService;
  final SongSearchIndex _downloadedSearchIndex = SongSearchIndex();
  final Map<String, Future<AudioOnlyStreamInfo?>> _prefetchedStreamInfo = {};
  final Map<String, DateTime> _lastProgressUpdate = {};
  Timer? _refreshTimer;
  bool _refreshPending = false;

  static const Duration _progressUpdateInterval = Duration(milliseconds: 100);
  static const Duration _refreshDelay = Duration(milliseconds: 40);

  /// Test hook: replaces the YouTube stream lookup with local test bytes.
  @visibleForTesting
  ({int totalBytes, Stream<List<int>> Function(int start, int end) openStream})?
  debugTransferSource;

  /// Test hook: counts rebuilds of the duplicate lookup index.
  @visibleForTesting
  int debugDuplicateIndexBuilds = 0;

  Map get downloads => _box.toMap();

  int get missingDownloadCount => downloadsNotifier.value
      .where((song) => isRetryableStatus(song['status']))
      .length;

  /// Total size in bytes of downloaded files that still exist on disk.
  Future<int> totalDownloadedBytes() async {
    var total = 0;
    for (final song in _box.values.whereType<Map>()) {
      if (song['status'] != 'DOWNLOADED') continue;
      final path = song['path']?.toString() ?? '';
      if (path.isEmpty) continue;
      try {
        final file = File(path);
        if (await file.exists()) total += await file.length();
      } catch (_) {
        // A missing or unreadable file adds no size.
      }
    }
    return total;
  }

  static bool isRetryableStatus(Object? status) =>
      status == 'DELETED' || status == 'FAILED';

  Listenable songListenable(String songId) {
    return _box.listenable(keys: [songId]);
  }

  Map? getDownload(String songId) {
    return _box.get(songId);
  }

  Map getCleanSong(Map song) {
    final Map clean = Map.from(song);
    clean.remove('status');
    clean.remove('path');
    clean.remove('playlists');
    return clean;
  }

  List? getDownloadedSongs(String? playlistId) {
    List? allSongs;
    if (playlistId == null) {
      allSongs = downloadsNotifier.value;
    } else {
      allSongs = playlistsNotifier.value[playlistId]?["songs"];
    }
    return allSongs
        ?.where((s) => getDownload(s['videoId'])?['status'] == 'DOWNLOADED')
        .map((s) => getCleanSong(s))
        .toList();
  }

  /// Searches downloaded songs with cached searchable text.
  List<Map<String, dynamic>> searchDownloadedSongs(
    String query, {
    int limit = 25,
  }) {
    if (query.trim().isEmpty || limit <= 0) return const [];
    if (!_downloadedSearchIndex.isLoaded) {
      final songs = <Map<String, dynamic>>[];
      for (final raw in _box.values) {
        if (raw is! Map || raw['status'] != 'DOWNLOADED') continue;
        songs.add(Map<String, dynamic>.from(getCleanSong(raw)));
      }
      _downloadedSearchIndex.rebuild(songs);
    }
    return _downloadedSearchIndex.search(query, limit: limit);
  }

  DownloadManager._(this._box) {
    _box.listenable().addListener(_onBoxChanged);
  }

  void _onBoxChanged() {
    if (!_box.isOpen) return;
    _downloadCopyIndex = null;
    _downloadedSearchIndex.clear();
    _refreshPending = true;
    _refreshTimer ??= Timer(_refreshDelay, () {
      _refreshTimer = null;
      if (!_refreshPending || !_box.isOpen) return;
      _refreshPending = false;
      unawaited(_refreshData());
    });
  }

  Future<void> _flushRefresh() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _refreshPending = false;
    if (!_box.isOpen) return;
    await _refreshData();
  }

  Future<void> reInit() async {
    await _cleanAndMigrateData();
    await _flushRefresh();
  }

  static Future<DownloadManager> create() async {
    final boxName = 'DOWNLOADS';
    await Hive.openBox(boxName);
    final instance = DownloadManager._(Hive.box(boxName));
    await instance._cleanAndMigrateData();
    await instance._flushRefresh();
    return instance;
  }

  Future<void> _cleanAndMigrateData() async {
    final activeIds = _activeDownloads.toSet();
    final queuedIds = _downloadQueue.map((e) => e['videoId']).toSet();
    final mapToUpdate = <String, Map>{};

    for (final key in _box.keys) {
      final raw = _box.get(key);
      if (raw is! Map) continue;
      final Map song = Map.from(raw);
      final id = key.toString();
      final rawVideoId = song['videoId'];
      if (rawVideoId is! String || rawVideoId != id) {
        song['videoId'] = id;
        mapToUpdate[id] = song;
      }
      String status = song['status'] ?? '';

      // 1) CHECK INTERRUPTED DOWNLOADS
      final isInvalidDownloading =
          status == 'DOWNLOADING' && !activeIds.contains(id);
      final isInvalidQueued = status == 'QUEUED' && !queuedIds.contains(id);
      if (isInvalidDownloading || isInvalidQueued) {
        final partPath = _partFilePath(id.toString());
        final hasPart = partPath != null && await File(partPath).exists();
        debugPrint("Cleaning up interrupted download: ${song['title']}");
        song['status'] = hasPart ? 'PAUSED' : 'DELETED';
        mapToUpdate[key.toString()] = song;
      } else if (status == 'DOWNLOADED') {
        final path = song['path'];
        if (path is! String || !await File(path).exists()) {
          song['status'] = 'DELETED';
          mapToUpdate[key.toString()] = song;
        }
      }

      // 2) MIGRATE OLD DOWNLOADS TO SONGS PLAYLIST
      if (song["playlists"] == null || song["playlists"] is! Map) {
        song["playlists"] = {
          songsPlaylistId: {
            "id": songsPlaylistId,
            "title": "Songs",
            "timestamp":
                song["downloadedAt"] ??
                song["timestamp"] ??
                DateTime.now().millisecondsSinceEpoch,
          },
        };
        mapToUpdate[key.toString()] = song;
      } else if (song["playlists"] is Map &&
          (song["playlists"] as Map).keys.contains("songs")) {
        // 2) RENAME OLD SONGS PLAYLIST
        final pl = song["playlists"].remove("songs");
        song["playlists"][songsPlaylistId] = pl;
        mapToUpdate[key.toString()] = song;
      }
    }
    // 1) UPDATE DOWNLOADS
    if (mapToUpdate.isNotEmpty) {
      await _box.putAll(mapToUpdate);
    }
  }

  Future<void> _refreshData() async {
    if (!_box.isOpen) return;
    _downloadCopyIndex = null;
    _downloadedSearchIndex.clear();
    // 1) LOAD DOWNLOADS FROM HIVE
    downloadsNotifier.value = _box.values.whereType<Map>().toList();

    // 2) BUILD PLAYLIST MAP
    final Map<String, Map<String, dynamic>> playlists = {};

    for (final song in downloadsNotifier.value) {
      final Map songPlaylists = Map.from(song["playlists"] ?? {});

      for (final entry in songPlaylists.entries) {
        final String id = entry.key;
        final value = entry.value;

        if (value is! Map) continue;

        final String title = value["title"] ?? "Unknown";

        playlists
            .putIfAbsent(
              id,
              () => {
                "id": id,
                "title": title,
                "type":
                    id == songsPlaylistId || id == FavouritesManager.playlistId
                    ? "PLAYLIST"
                    : "ALBUM",
                "songs": <Map<String, dynamic>>[],
              },
            )["songs"]
            .add(Map<String, dynamic>.from(song));

        // ALBUM → PLAYLIST upgrade logic (unchanged, but safe)
        if (playlists[id]!["type"] == "ALBUM" &&
            playlists[id]!["title"] != song["album"]?["name"]) {
          playlists[id]!["type"] = "PLAYLIST";
        }
      }
    }

    // 3) SORT SONGS INSIDE PLAYLISTS
    for (final playlist in playlists.values) {
      final String playlistId = playlist["id"];

      (playlist["songs"] as List).sort((a, b) {
        final aTs = a["playlists"]?[playlistId]?["timestamp"] ?? 0;
        final bTs = b["playlists"]?[playlistId]?["timestamp"] ?? 0;
        return aTs.compareTo(bTs);
      });
    }

    // 4) UPDATE STATE IF CHANGED
    if (!const DeepCollectionEquality().equals(
      playlistsNotifier.value,
      playlists,
    )) {
      playlistsNotifier.value = playlists;
    }
  }

  List<Map> getDownloadQueue() {
    return _downloadQueue.toList();
  }

  ValueNotifier<double>? getProgressNotifier(String videoId) {
    return _activeDownloadProgress[videoId];
  }

  void _startTrackingProgress(String videoId) {
    _activeDownloadProgress[videoId]?.dispose();
    _activeDownloadProgress[videoId] = ValueNotifier(0.0);
    _lastProgressUpdate.remove(videoId);
  }

  void _updateTrackingProgress(String videoId, double value) {
    final notifier = _activeDownloadProgress[videoId];
    if (notifier == null) return;
    final clamped = value.clamp(0.0, 1.0).toDouble();
    if (clamped >= 1.0) {
      if (notifier.value != clamped) notifier.value = clamped;
      return;
    }
    final now = DateTime.now();
    final last = _lastProgressUpdate[videoId];
    if (last == null || now.difference(last) >= _progressUpdateInterval) {
      _lastProgressUpdate[videoId] = now;
      if (notifier.value != clamped) notifier.value = clamped;
    }
  }

  void _stopTrackingProgress(String videoId) {
    _lastProgressUpdate.remove(videoId);
    if (_activeDownloadProgress.containsKey(videoId)) {
      _activeDownloadProgress[videoId]!.dispose();
      _activeDownloadProgress.remove(videoId);
    }
  }

  Future<void> restoreDownloads({List? songs}) async {
    final songsToRestore = songs ?? downloadsNotifier.value;
    for (var song in songsToRestore) {
      final storedSong = _box.get(song['videoId']);
      if (storedSong != null) {
        final status = storedSong['status'];
        final path = storedSong['path'];
        final isFileMissing =
            status == 'DOWNLOADED' &&
            (path is! String || !(await File(path).exists()));
        if (isRetryableStatus(status) || isFileMissing) {
          _downloadSongRequested(
            Map<String, dynamic>.from(storedSong),
            checkLocalDuplicates: false,
          );
        }
      }
    }
  }

  /// Replaces all download records. Active and queued downloads are stopped
  /// first so they cannot write old records back later.
  Future<void> setDownloads(Map downloads) async {
    final checked = <String, dynamic>{};
    for (final entry in downloads.entries) {
      if (entry.key is! String ||
          (entry.key as String).trim().isEmpty ||
          entry.value is! Map) {
        continue;
      }
      checked[entry.key as String] = entry.value;
    }
    await _stopDownloadsForRestore();
    await _replaceDownloadsRaw(checked);
  }

  Map get downloadsSnapshot => _box.toMap();

  Future<void> restoreDownloadsSnapshot(Map snapshot) async {
    await _stopDownloadsForRestore();
    await _replaceDownloadsRaw(snapshot);
  }

  Future<void> _replaceDownloadsRaw(Map downloads) async {
    _prefetchedStreamInfo.clear();
    await _box.clear();
    for (final entry in downloads.entries) {
      await _box.put(entry.key, entry.value);
    }
    _downloadCopyIndex = null;
    await _flushRefresh();
  }

  Future<void> _stopDownloadsForRestore() async {
    _downloadEpoch++;
    for (final id in _downloadCancelSignals.keys.toList()) {
      _cancelDownloadActivity(id);
    }
    _downloadQueue.clear();
    _activeDownloads.clear();
    _downloadTokens.clear();
    _pausedDownloads.clear();
    _pendingDownloads.clear();
    _prefetchedStreamInfo.clear();
    for (final id in _activeDownloadProgress.keys.toList()) {
      _stopTrackingProgress(id);
    }
  }

  bool _isAllowedDownloadPath(String path) {
    if (!GetIt.I.isRegistered<FileStorage>()) return false;
    final root = GetIt.I<FileStorage>().musicPath;
    return FileStorage.isPathWithin(root, path);
  }

  /// Stops the current request for [id] and wakes a stalled stream.
  void _cancelDownloadActivity(String id) {
    final signal = _downloadCancelSignals.remove(id);
    if (signal != null && !signal.isCompleted) signal.complete();
    final client = _activeStreamClients.remove(id);
    client?.close();
  }

  Stream<List<int>> _cancelableStream(
    Stream<List<int>> source,
    Future<void> cancelSignal, {
    required void Function() onCancel,
  }) async* {
    final controller = StreamController<List<int>>();
    StreamSubscription<List<int>>? subscription;
    var finished = false;
    var cleaned = false;

    void cleanup() {
      if (cleaned) return;
      cleaned = true;
      onCancel();
    }

    void finish([Object? error, StackTrace? stackTrace]) {
      if (finished) return;
      finished = true;
      cleanup();
      if (error != null) {
        controller.addError(error, stackTrace ?? StackTrace.current);
      }
      if (!controller.isClosed) controller.close();
    }

    cancelSignal.then((_) {
      if (finished) return;
      subscription?.cancel();
      finish(DownloadCanceledException());
    });

    subscription = source.listen(
      (data) {
        if (!finished) controller.add(data);
      },
      onError: (Object error, StackTrace stackTrace) {
        finish(error, stackTrace);
      },
      onDone: finish,
      cancelOnError: true,
    );

    try {
      yield* controller.stream;
    } finally {
      finished = true;
      cleanup();
      await subscription.cancel();
      if (!controller.isClosed) await controller.close();
    }
  }

  /// Deletes old downloaded files that no restored record uses.
  Future<void> cleanupUnusedDownloadFiles({
    required Map oldDownloads,
    required Map newDownloads,
  }) async {
    final keep = <String>{};
    for (final value in newDownloads.values) {
      if (value is! Map) continue;
      final path = value['path'];
      if (path is String && path.trim().isNotEmpty) keep.add(path);
    }
    for (final entry in oldDownloads.entries) {
      final value = entry.value;
      if (value is Map) {
        final path = value['path'];
        if (path is String &&
            path.trim().isNotEmpty &&
            !keep.contains(path) &&
            _isAllowedDownloadPath(path)) {
          try {
            LocalCoverCache.remove(path);
            final file = File(path);
            if (await file.exists()) await file.delete();
          } catch (e) {
            AppLogger.error(
              'download',
              'Could not remove old download file $path',
              error: e,
            );
          }
        }
      }
      if (!newDownloads.containsKey(entry.key)) {
        await _deletePart(entry.key.toString());
      }
    }
  }

  /// Returns an existing copy of [song] in Downloads, Local files or an
  /// active download, or null when the song is not in the library.
  DownloadDuplicate? findDuplicate(Map song) {
    return _findDuplicate(
      song,
      includeLocalFiles: true,
      allowSameIdInProgress: false,
    );
  }

  /// Returns a downloaded or local copy whose file exists on disk, ignoring
  /// active downloads. Playback and filters use this to know when a song can
  /// play offline.
  DownloadDuplicate? findExistingCopy(Map song) {
    return _findDuplicate(
      song,
      includeLocalFiles: true,
      allowSameIdInProgress: true,
      includeInProgress: false,
    );
  }

  DownloadDuplicate? _findDuplicate(
    Map song, {
    required bool includeLocalFiles,
    required bool allowSameIdInProgress,
    bool includeInProgress = true,
  }) {
    final id = song['videoId']?.toString().trim() ?? '';
    final key = songDuplicateKey(song);
    if (includeInProgress &&
        !allowSameIdInProgress &&
        id.isNotEmpty &&
        _isSameIdActiveOrQueued(id)) {
      return DownloadDuplicate(
        kind: DownloadDuplicateKind.downloading,
        videoId: id,
      );
    }
    final pendingId = includeInProgress && key != null
        ? _pendingDownloads[key]
        : null;
    if (pendingId != null) {
      return DownloadDuplicate(
        kind: DownloadDuplicateKind.downloading,
        videoId: pendingId,
      );
    }
    final downloads = _downloadCopyIndex ??= _buildDownloadCopyIndex();
    for (final entry in downloads.matching(id, key)) {
      final sameId = id.isNotEmpty && entry.id == id;
      final status = entry.status;
      if (sameId && allowSameIdInProgress && status != 'DOWNLOADED') {
        continue;
      }
      if (status == 'DOWNLOADED') {
        if (entry.path.trim().isNotEmpty && _fileExistsSync(entry.path)) {
          return DownloadDuplicate(
            kind: DownloadDuplicateKind.downloads,
            path: entry.path,
            videoId: entry.id,
          );
        }
        continue;
      }
      if (!includeInProgress) continue;
      if (status == 'DOWNLOADING' || status == 'QUEUED') {
        return DownloadDuplicate(
          kind: DownloadDuplicateKind.downloading,
          videoId: entry.id,
        );
      }
      if (status == 'PAUSED') {
        if (sameId) continue;
        return DownloadDuplicate(
          kind: DownloadDuplicateKind.downloading,
          videoId: entry.id,
        );
      }
    }
    if (!includeLocalFiles) return null;
    final localService = _localMusicForDuplicateCache();
    if (localService != null) {
      final local = _localCopyIndex ??= _buildLocalCopyIndex(localService);
      for (final entry in local.matching(id, key)) {
        if (_fileExistsSync(entry.path)) {
          return DownloadDuplicate(
            kind: DownloadDuplicateKind.localFiles,
            path: entry.path,
            videoId: entry.id,
          );
        }
      }
    }
    return null;
  }

  _CopyIndex _buildDownloadCopyIndex() {
    debugDuplicateIndexBuilds++;
    final index = _CopyIndex();
    var order = 0;
    for (final raw in _box.values) {
      if (raw is! Map) continue;
      index.add(
        _IndexedCopy(
          order: order++,
          id: raw['videoId']?.toString() ?? '',
          key: songDuplicateKey(raw),
          status: raw['status']?.toString() ?? '',
          path: raw['path']?.toString() ?? '',
        ),
      );
    }
    return index;
  }

  _CopyIndex _buildLocalCopyIndex(LocalMusicService service) {
    final index = _CopyIndex();
    var order = 0;
    for (final local in service.songs) {
      final path = local['filePath']?.toString() ?? '';
      if (path.trim().isEmpty) continue;
      index.add(
        _IndexedCopy(
          order: order++,
          id: local['videoId']?.toString() ?? '',
          key: songDuplicateKey(local),
          status: '',
          path: path,
        ),
      );
    }
    return index;
  }

  LocalMusicService? _localMusicForDuplicateCache() {
    final LocalMusicService? service = GetIt.I.isRegistered<LocalMusicService>()
        ? GetIt.I<LocalMusicService>()
        : null;
    if (!identical(service, _watchedLocalMusicService)) {
      _watchedLocalMusicService?.removeListener(_onLocalMusicChanged);
      _watchedLocalMusicService = service;
      service?.addListener(_onLocalMusicChanged);
      _localCopyIndex = null;
    }
    return service;
  }

  void _onLocalMusicChanged() {
    _localCopyIndex = null;
  }

  bool _isSameIdActiveOrQueued(String id) {
    return _activeDownloads.contains(id) ||
        _downloadTokens.containsKey(id) ||
        _downloadQueue.any((item) => item['videoId']?.toString() == id);
  }

  bool _fileExistsSync(String path) {
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  Future<void> _attachRequestToDuplicate(
    Map song,
    String id,
    DownloadDuplicate duplicate,
  ) async {
    if (duplicate.kind == DownloadDuplicateKind.localFiles) return;
    final existingId = duplicate.videoId;
    if (existingId == null || existingId.isEmpty) return;
    if (existingId == id) {
      if (duplicate.kind == DownloadDuplicateKind.downloads) {
        await _updateSongMetadata(id, {...song, 'status': 'DOWNLOADED'});
      } else if (song['playlists'] is Map) {
        await _updateSongMetadata(id, {'playlists': song['playlists']});
      }
      return;
    }
    final playlists = song['playlists'];
    if (playlists is Map) {
      await _updateSongMetadata(existingId, <String, dynamic>{
        'playlists': playlists,
      });
    }
  }

  Future<void> downloadSong(Map songToDownaload) {
    return _downloadSongRequested(songToDownaload, checkLocalDuplicates: true);
  }

  Future<void> _downloadSongRequested(
    Map songToDownaload, {
    required bool checkLocalDuplicates,
  }) async {
    final rawId = songToDownaload['videoId'];
    if (rawId is! String || rawId.trim().isEmpty) return;
    // Added "songs" playlist if needed
    final Map song = {
      ...songToDownaload,
      'playlists':
          songToDownaload['playlists'] ??
          {
            songsPlaylistId: {
              'title': 'Songs',
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            },
          },
    };
    final id = rawId;
    final queueSong = _downloadQueue.firstWhereOrNull(
      (item) => item['videoId'] == id,
    );
    if (_activeDownloads.contains(id) ||
        _downloadTokens.containsKey(id) ||
        queueSong != null) {
      // Already downloading or queued, just update metadata.
      await _updateSongMetadata(id, {...song});
      _downloadNext();
      return;
    }
    final duplicate = _findDuplicate(
      song,
      includeLocalFiles: checkLocalDuplicates,
      allowSameIdInProgress: true,
    );
    if (duplicate != null) {
      await _attachRequestToDuplicate(song, id, duplicate);
      final stored = _box.get(id);
      if (stored is Map && stored['status'] == 'QUEUED') {
        await _box.delete(id);
        await _deletePart(id);
      }
      _downloadNext();
      await _flushRefresh();
      return;
    }
    final pendingKey = songDuplicateKey(song);
    if (pendingKey != null) _pendingDownloads[pendingKey] = id;
    Object? token;
    try {
      token = await _downloadStart(song);
    } catch (_) {
      if (pendingKey != null) _pendingDownloads.remove(pendingKey);
      rethrow;
    }
    if (token == null) {
      if (pendingKey != null) _pendingDownloads.remove(pendingKey);
      await _flushRefresh();
      return;
    }
    // Execute download process
    final epoch = _downloadEpoch;
    final cancelCompleter = Completer<void>();
    _downloadCancelSignals[id] = cancelCompleter;
    final run = _downloadSong(song, token, epoch, cancelCompleter.future);
    _downloadRuns[id] = run;
    try {
      await run;
    } finally {
      if (pendingKey != null) _pendingDownloads.remove(pendingKey);
      if (identical(_downloadCancelSignals[id], cancelCompleter)) {
        _downloadCancelSignals.remove(id);
      }
      if (_downloadEpoch == epoch) {
        if (identical(_downloadRuns[id], run)) _downloadRuns.remove(id);
        _downloadEnd(song, token);
        _downloadNext();
      } else if (identical(_downloadRuns[id], run)) {
        _downloadRuns.remove(id);
      }
      await _flushRefresh();
    }
  }

  Future<void> pauseDownload(String videoId) async {
    final stored = _box.get(videoId);
    final status = stored is Map ? stored['status'] : null;
    if (status == 'DOWNLOADED' || status == 'FAILED' || status == 'DELETED') {
      return; // The download already ended.
    }
    final isActive =
        _activeDownloads.contains(videoId) ||
        _downloadRuns.containsKey(videoId);
    final isQueued = _downloadQueue.any((item) => item['videoId'] == videoId);
    if (!isActive && !isQueued) return; // Already done or not started yet.
    _pausedDownloads.add(videoId);
    _dropPrefetchedStreamInfo(videoId);
    _downloadQueue.removeWhere((item) => item['videoId'] == videoId);
    if (isActive) {
      _cancelDownloadActivity(videoId);
      _activeDownloads.remove(videoId);
      _downloadTokens.remove(videoId);
    }
    await _updateSongMetadata(videoId, {'status': 'PAUSED', 'error': null});
    _prefetchNextQueuedSongs();
    _downloadNext();
    await _flushRefresh();
  }

  Future<void> resumeDownload(Map song) async {
    final id = song['videoId'];
    if (id == null) return;
    _pausedDownloads.remove(id);
    // Wait for the paused run to close its part file before a new run starts.
    final priorRun = _downloadRuns[id];
    if (priorRun != null) await priorRun;
    if (_pausedDownloads.contains(id)) return; // Paused again while waiting.
    // Use the stored entry so callers can pass a cleaned song map.
    final stored = _box.get(id);
    final source = stored is Map
        ? Map<String, dynamic>.from(stored)
        : Map<String, dynamic>.from(song);
    await _downloadSongRequested(source, checkLocalDuplicates: false);
  }

  String _downloadErrorText(Object error) {
    var text = error.toString().replaceFirst(
      RegExp(r'^(Exception|DownloadPermanentException):\s*'),
      '',
    );
    if (text.length > 160) text = '${text.substring(0, 157)}...';
    return text.isEmpty ? 'Download failed.' : text;
  }

  String? _partFilePath(String videoId) {
    if (!isSafeDownloadId(videoId) || !GetIt.I.isRegistered<FileStorage>()) {
      return null;
    }
    return safePartialPath(GetIt.I<FileStorage>().musicPath, videoId);
  }

  Future<File> _partFile(String videoId) async {
    final path = _partFilePath(videoId);
    if (path == null) {
      throw ArgumentError.value(videoId, 'videoId', 'Unsafe download id');
    }
    final file = File(path);
    await file.parent.create(recursive: true);
    return file;
  }

  Future<void> _deletePart(String videoId) async {
    try {
      final path = _partFilePath(videoId);
      if (path == null) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> _downloadSong(
    Map song,
    Object token,
    int epoch,
    Future<void> cancelSignal,
  ) async {
    final id = song['videoId'] as String;
    bool isCurrent() => _downloadEpoch == epoch && _downloadTokens[id] == token;
    Future<void> writeMetadata(Map<String, dynamic> metadata) async {
      if (!isCurrent()) throw DownloadCanceledException();
      await _updateSongMetadata(id, metadata);
    }

    try {
      await writeMetadata({...song, 'status': 'DOWNLOADING', 'error': null});
      _startTrackingProgress(id);

      final storage = GetIt.I<FileStorage>();
      if (!(await storage.requestPermissions())) {
        throw Exception('Storage permissions not granted.');
      }

      // Fetch cover art while the audio downloads.
      final coverFuture = _fetchCoverArtSafely(storage, song);

      final testSource = debugTransferSource;
      AudioOnlyStreamInfo? audioSource;
      final int total;
      if (testSource != null) {
        total = testSource.totalBytes;
      } else {
        final info = await _getSongInfoWithPrefetch(
          id,
          GetIt.I<SettingsManager>().downloadQuality.name.toLowerCase(),
        );
        audioSource = info;
        total = info.size.totalBytes;
      }
      _ensureActive(song, token);

      if (total <= 0) {
        throw const DownloadPermanentException('Audio stream has no data.');
      }
      await _ensureFreeSpace(total);

      final partFile = await _partFile(id);
      await DownloadTransfer.downloadToFileWithRetry(
        file: partFile,
        totalBytes: total,
        openStream: (start, end) {
          if (testSource != null) {
            return _cancelableStream(
              testSource.openStream(start, end),
              cancelSignal,
              onCancel: () {},
            );
          }
          final client = AudioStreamClient();
          _activeStreamClients[id] = client;
          final source = client.getAudioStream(
            audioSource!,
            start: start,
            end: end,
          );
          return _cancelableStream(
            source,
            cancelSignal,
            onCancel: () {
              client.close();
              if (identical(_activeStreamClients[id], client)) {
                _activeStreamClients.remove(id);
              }
            },
          );
        },
        ensureActive: () => _ensureActive(song, token),
        onProgress: (receivedBytes) {
          _updateTrackingProgress(
            id,
            (receivedBytes / total).clamp(0.0, 1.0).toDouble(),
          );
        },
        onAttemptError: (error, stackTrace, attempt) {
          AppLogger.error(
            'download',
            'Attempt $attempt failed for ${song['title']}',
            error: error,
            stackTrace: stackTrace,
          );
        },
      );
      _ensureActive(song, token);

      // Do not hold the finished audio for a slow cover request.
      Uint8List? coverArt;
      try {
        coverArt = await coverFuture.timeout(
          const Duration(milliseconds: 500),
          onTimeout: () => null,
        );
      } catch (_) {
        coverArt = null;
      }
      final file = await storage.saveDownloadedFile(
        partFile,
        song,
        expectedBytes: total,
        coverArt: coverArt,
      );
      if (file == null) {
        throw Exception('File saving failed');
      }
      try {
        _ensureActive(song, token);
      } on DownloadCanceledException {
        try {
          await file.delete();
        } catch (_) {}
        rethrow;
      }
      try {
        // The size is checked before tags are added, inside saveDownloadedFile.
        await DownloadTransfer.verifyAudioHeader(file);
      } catch (_) {
        await _deletePart(id);
        rethrow;
      }
      await _deletePart(id);
      await writeMetadata({
        'status': 'DOWNLOADED',
        'path': file.path,
        'error': null,
      });
    } on DownloadCanceledException {
      debugPrint('Download cancelled by user: $id');
      if (_downloadEpoch == epoch && _pausedDownloads.remove(id)) {
        await _updateSongMetadata(id, {'status': 'PAUSED', 'error': null});
      }
    } catch (e, s) {
      AppLogger.error(
        'download',
        'Download failed for ${song['title']}',
        error: e,
        stackTrace: s,
      );
      if (_downloadEpoch == epoch) {
        await _updateSongMetadata(id, {
          'status': 'FAILED',
          'error': _downloadErrorText(e),
        });
      }
    } finally {
      // A restored or newer run may now own the stream client for this ID.
      if (_downloadTokens[id] == token) {
        final client = _activeStreamClients.remove(id);
        client?.close();
      }
      if (_downloadEpoch == epoch &&
          (_downloadTokens[id] == null || _downloadTokens[id] == token)) {
        _stopTrackingProgress(id);
      }
    }
  }

  Future<Uint8List?> _fetchCoverArtSafely(FileStorage storage, Map song) async {
    try {
      return await storage.fetchCoverArt(song);
    } catch (_) {
      return null;
    }
  }

  Future<void> _ensureFreeSpace(int bytes) async {
    if (!Platform.isLinux) return;
    int? availableKb;
    try {
      final directory = GetIt.I<FileStorage>().musicPath;
      final result = await Process.run('df', ['-k', directory]);
      if (result.exitCode != 0) return;
      final lines = (result.stdout as String)
          .trim()
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList();
      if (lines.length < 2) return;
      final fields = lines.last.trim().split(RegExp(r'\s+'));
      if (fields.length < 4) return;
      availableKb = int.tryParse(fields[3]);
    } catch (_) {
      // If free space cannot be checked, try the download anyway.
      return;
    }
    final needed = bytes + 5 * 1024 * 1024;
    if (availableKb != null && availableKb * 1024 < needed) {
      throw Exception('Not enough free space for this download.');
    }
  }

  /// Finds downloads that match files in [folderPath] without changing data.
  Future<Map<String, Map<String, dynamic>>> findRelinkUpdates(
    String folderPath,
  ) async {
    final root = Directory(folderPath);
    if (!await root.exists()) return {};
    final Map<String, String> filesByName = {};
    final seenNames = <String>{};
    try {
      await for (final entity in root.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (!seenNames.add(name)) {
          // Two files share this name. Keep neither, because picking one
          // could link a song to the wrong file.
          filesByName.remove(name);
          continue;
        }
        filesByName[name] = entity.path;
      }
    } catch (e) {
      AppLogger.error(
        'download',
        'Could not scan folder $folderPath',
        error: e,
      );
      return {};
    }
    return DownloadTransfer.planRelink(
      downloads: _box.toMap(),
      filesByName: filesByName,
      isRetryable: isRetryableStatus,
      expectedFileName: _expectedFileName,
    );
  }

  Future<int> applyRelinkUpdates(
    Map<String, Map<String, dynamic>> updates,
  ) async {
    var applied = 0;
    for (final entry in updates.entries) {
      final current = _box.get(entry.key);
      if (current is! Map) continue;
      // Only a record that is still waiting for its file may be linked.
      if (!isRetryableStatus(current['status'])) continue;
      final path = entry.value['path'];
      if (path is! String || path.trim().isEmpty) continue;
      // Merge into the current record so edits made while the folder picker
      // or dialog was open are not overwritten by an old snapshot.
      final merged = Map<String, dynamic>.from(current);
      merged['videoId'] ??= entry.key;
      merged['path'] = path;
      merged['status'] = 'DOWNLOADED';
      await _box.put(entry.key, merged);
      applied++;
    }
    await _flushRefresh();
    return applied;
  }

  String _expectedFileName(Map song) {
    final title = song['title']?.toString() ?? '';
    return FileStorage.musicFileName(title);
  }

  Future<void> _updateSongMetadata(String key, Map newMetadata) async {
    Map? song = _box.get(key);
    if (song != null) {
      if (newMetadata.containsKey('playlists')) {
        Map<String, dynamic> mergedPlaylists = {};
        if (song['playlists'] != null) {
          (song['playlists'] as Map).forEach((k, v) {
            mergedPlaylists[k] = Map<String, dynamic>.from(v);
          });
        }
        (newMetadata['playlists'] as Map).forEach((k, v) {
          mergedPlaylists[k] = Map<String, dynamic>.from(v);
        });
        song['playlists'] = mergedPlaylists;
        newMetadata.remove('playlists');
      }
      await _box.put(key, {...song, ...newMetadata});
    } else {
      await _box.put(key, newMetadata);
    }
  }

  Future<Object?> _downloadStart(Map song) async {
    final id = song['videoId'] as String;
    // Check again without an await before claiming a slot or queue entry.
    if (_activeDownloads.contains(id) ||
        _downloadTokens.containsKey(id) ||
        _downloadQueue.any((item) => item['videoId'] == id)) {
      return null;
    }
    if (_activeDownloads.length >= maxConcurrentDownloads) {
      _downloadQueue.add(song);
      _prefetchNextQueuedSongs();
      await _updateSongMetadata(id, {
        ...song,
        'status': 'QUEUED',
        'error': null,
      });
      return null;
    }
    _activeDownloads.add(id);
    final token = Object();
    _downloadTokens[id] = token;
    return token;
  }

  void _ensureActive(Map song, Object token) {
    final id = song['videoId'];
    if (_downloadTokens[id] != token) {
      throw DownloadCanceledException();
    }
  }

  void _downloadEnd(Map song, [Object? token]) {
    final id = song['videoId'];
    if (token != null && _downloadTokens[id] != token) return;
    _activeDownloads.remove(id);
    _downloadTokens.remove(id);
  }

  void _downloadNext() {
    _prefetchNextQueuedSongs();
    if (_downloadQueue.isNotEmpty &&
        _activeDownloads.length < maxConcurrentDownloads) {
      _downloadSongRequested(
        _downloadQueue.removeFirst(),
        checkLocalDuplicates: false,
      );
    }
  }

  Future<void> _deleteSongInstance(Map song) async {
    final rawId = song['videoId'];
    if (rawId == null) return;
    final id = rawId.toString();
    if (id.isEmpty) return;
    song['videoId'] = id;
    _pausedDownloads.remove(id);
    _dropPrefetchedStreamInfo(id);
    _cancelDownloadActivity(id);
    // Remove Song from Queue
    if (song['status'] == "QUEUED") {
      _downloadQueue.removeWhere((item) => item['videoId']?.toString() == id);
    } else if (song['status'] == "DOWNLOADING" || song['status'] == "PAUSED") {
      _downloadEnd(song);
    }
    // Let a cancelled run close its sink before removing the .part file.
    final priorRun = _downloadRuns[id];
    if (priorRun != null) {
      try {
        await priorRun;
      } catch (_) {
        // The record is being deleted, so its error no longer matters.
      }
    }
    await _deletePart(id);
    // Delete Song from box
    await _box.delete(id);
    // Remove the file only when it is inside the app music folder.
    final rawPath = song['path'];
    if (rawPath is String &&
        rawPath.trim().isNotEmpty &&
        _isAllowedDownloadPath(rawPath)) {
      try {
        LocalCoverCache.remove(rawPath);
        final file = File(rawPath);
        if (await file.exists()) await file.delete();
      } catch (e) {
        AppLogger.error(
          'download',
          'Could not remove download file $rawPath',
          error: e,
        );
      }
    }
    _downloadNext();
  }

  Future<String> deleteSong({
    required String key,
    String playlistId = songsPlaylistId,
  }) async {
    final rawSong = _box.get(key);
    if (rawSong is! Map) return 'Song not found.';
    final song = Map<String, dynamic>.from(rawSong);
    song['videoId'] ??= key;
    final rawPlaylists = song['playlists'];
    if (rawPlaylists is! Map) {
      await _deleteSongInstance(song);
      await _flushRefresh();
      return 'Song deleted successfully.';
    }
    final playlists = Map<String, dynamic>.from(rawPlaylists);
    if (!playlists.containsKey(playlistId)) {
      return 'Song not found in this playlist.';
    }
    playlists.remove(playlistId);
    song['playlists'] = playlists;
    if (playlists.isEmpty) {
      await _deleteSongInstance(song);
    } else {
      if (song['status'] == "QUEUED") {
        for (var item in _downloadQueue) {
          if (item['videoId'] == song['videoId']) {
            item['playlists'] = playlists;
            break;
          }
        }
      }
      await _box.put(key, song);
    }
    await _flushRefresh();
    return 'Song deleted successfully.';
  }

  /// Removes each selected download and its file from every playlist.
  Future<void> deleteDownloads(Iterable<String> keys) async {
    for (final key in keys.toSet()) {
      final raw = _box.get(key);
      if (raw is! Map) continue;
      final song = Map<String, dynamic>.from(raw);
      final rawId = song['videoId'];
      if (rawId == null || rawId.toString().isEmpty) {
        song['videoId'] = key;
      }
      await _deleteSongInstance(song);
    }
    await _flushRefresh();
  }

  Future<void> deleteAllSongs() async {
    final songs = _box.values.whereType<Map>().toList();
    for (final song in songs) {
      await _deleteSongInstance(song);
    }
    await _flushRefresh();
  }

  Future<void> updateStatus(String key, String status) async {
    Map? song = _box.get(key);
    if (song != null) {
      song['status'] = status;
      await _box.put(key, song);
    }
  }

  Future<List> _getSongs({
    String? playlistId,
    int maxContinuations = 50, // playlist and albums with up to 24 * 51 songs
  }) async {
    final songs = [];
    if (playlistId != null) {
      Map result = await GetIt.I<YTMusic>().getNextSongList(
        playlistId: playlistId,
      );
      songs.addAll(result['contents']);
      String? continuation = result['continuation'];
      while (maxContinuations > 0 && continuation != null) {
        result = await GetIt.I<YTMusic>().getNextSongList(
          continuation: continuation,
        );
        songs.addAll(result['contents']);
        continuation = result['continuation'];
        maxContinuations -= 1;
      }
    }
    return songs;
  }

  Future<DownloadPlaylistResult> downloadPlaylist(Map playlist) async {
    final rawSongs = playlist['isPredefined'] == false
        ? playlist['songs']
        : await _getSongs(
            playlistId: playlist['playlistId'],
            maxContinuations: playlist['type'] == 'ARTIST' ? 0 : 50,
          );
    final songs = rawSongs is List ? rawSongs : const [];
    int timestamp = DateTime.now().millisecondsSinceEpoch;
    var started = 0;
    final skipped = <DownloadDuplicate>[];
    for (final raw in songs) {
      if (raw is! Map) continue;
      final song = <String, dynamic>{
        ...raw,
        'playlists': {
          playlist['playlistId']: {
            'title': playlist['title'],
            'timestamp': timestamp++,
          },
        },
      };
      final id = song['videoId']?.toString().trim() ?? '';
      if (id.isEmpty) continue;
      final duplicate = findDuplicate(song);
      if (duplicate != null) {
        skipped.add(duplicate);
        await _attachRequestToDuplicate(song, id, duplicate);
        continue;
      }
      started++;
      unawaited(downloadSong(song));
    }
    await _flushRefresh();
    return DownloadPlaylistResult(started: started, skipped: skipped);
  }

  String _streamInfoKey(String videoId, String quality) =>
      '$videoId|$quality';

  Future<AudioOnlyStreamInfo> _getSongInfoWithPrefetch(
    String videoId,
    String quality,
  ) async {
    final key = _streamInfoKey(videoId, quality);
    final prefetched = _prefetchedStreamInfo.remove(key);
    if (prefetched != null) {
      final info = await prefetched;
      if (info != null) return info;
    }
    return _getSongInfo(videoId, quality: quality);
  }

  /// Returns the queued songs that should start a stream lookup now.
  ///
  /// Songs that are already prefetched use one of the limited slots, so a
  /// long queue only looks up the next songs that can start soon.
  @visibleForTesting
  static List<Map> prefetchCandidates(
    Iterable<Map> queue, {
    required bool Function(String videoId) isPrefetched,
    int limit = maxConcurrentDownloads,
  }) {
    final result = <Map>[];
    var count = 0;
    for (final queued in queue) {
      if (count >= limit) break;
      final id = queued['videoId']?.toString() ?? '';
      if (id.isEmpty) continue;
      count++;
      if (!isPrefetched(id)) result.add(queued);
    }
    return result;
  }

  void _prefetchNextQueuedSongs() {
    if (debugTransferSource != null) return;
    if (!GetIt.I.isRegistered<SettingsManager>()) return;
    final quality = GetIt.I<SettingsManager>().downloadQuality.name
        .toLowerCase();
    final candidates = prefetchCandidates(
      _downloadQueue,
      isPrefetched: (id) =>
          _prefetchedStreamInfo.containsKey(_streamInfoKey(id, quality)),
    );
    for (final queued in candidates) {
      final id = queued['videoId'].toString();
      final key = _streamInfoKey(id, quality);
      late final Future<AudioOnlyStreamInfo?> entry;
      entry = _getSongInfo(id, quality: quality).then<AudioOnlyStreamInfo?>(
        (info) => info,
        onError: (Object error, StackTrace stackTrace) {
          if (identical(_prefetchedStreamInfo[key], entry)) {
            _prefetchedStreamInfo.remove(key);
          }
          return null;
        },
      );
      _prefetchedStreamInfo[key] = entry;
    }
  }

  void _dropPrefetchedStreamInfo(String videoId) {
    _prefetchedStreamInfo.removeWhere(
      (key, _) => key.startsWith('$videoId|'),
    );
  }

  Future<AudioOnlyStreamInfo> _getSongInfo(
    String videoId, {
    String quality = 'high',
  }) async {
    try {
      StreamManifest manifest = await getAudioManifest(ytExplode, videoId);
      List<AudioOnlyStreamInfo> streamInfos = manifest.audioOnly
          .where((a) => a.container == StreamContainer.mp4)
          .sortByBitrate()
          .reversed
          .toList();
      return quality == 'low' ? streamInfos.first : streamInfos.last;
    } catch (e) {
      rethrow;
    }
  }
}
