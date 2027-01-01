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

import 'app_logger.dart';
import 'download_utils.dart';
import 'file_storage.dart';
import 'settings_manager.dart';
import 'favourites_manager.dart';
import 'stream_client.dart';
import 'youtube_clients.dart';

export 'download_utils.dart' show DownloadCanceledException;

YoutubeExplode ytExplode = YoutubeExplode();

class DownloadManager {
  final Box _box;
  Client client = Client();
  ValueNotifier<List<Map>> downloadsNotifier = ValueNotifier([]);
  ValueNotifier<Map<String, Map>> playlistsNotifier = ValueNotifier({});
  final Map<String, ValueNotifier<double>> _activeDownloadProgress = {};
  static const String songsPlaylistId = 'SNGS';
  final int maxConcurrentDownloads = 3; // Limit concurrent downloads
  final Queue<String> _activeDownloads =
      Queue<String>(); // Currently active downloads
  final Map<String, Object> _downloadTokens = {};
  final Map<String, Future<void>> _downloadRuns = {};
  final Map<String, Completer<void>> _downloadCancelSignals = {};
  final Map<String, AudioStreamClient> _activeStreamClients = {};
  final Set<String> _pausedDownloads = {};
  final Queue<Map> _downloadQueue = Queue<Map>(); // Queue for pending downloads
  int _downloadEpoch = 0;

  /// Test hook: replaces the YouTube stream lookup with local test bytes.
  @visibleForTesting
  ({int totalBytes, Stream<List<int>> Function(int start, int end) openStream})?
  debugTransferSource;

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

  DownloadManager._(this._box) {
    _box.listenable().addListener(() {
      _refreshData();
    });
  }

  Future<void> reInit() async {
    await _cleanAndMigrateData();
    await _refreshData();
  }

  static Future<DownloadManager> create() async {
    final boxName = 'DOWNLOADS';
    await Hive.openBox(boxName);
    final instance = DownloadManager._(Hive.box(boxName));
    await instance._cleanAndMigrateData();
    await instance._refreshData();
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
  }

  void _updateTrackingProgress(String videoId, double value) {
    _activeDownloadProgress[videoId]?.value = value;
  }

  void _stopTrackingProgress(String videoId) {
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
          downloadSong(Map<String, dynamic>.from(storedSong));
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
    await _box.clear();
    for (final entry in downloads.entries) {
      await _box.put(entry.key, entry.value);
    }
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

  Future<void> downloadSong(Map songToDownaload) async {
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
    final Map? existing = _box.get(id);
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
    if (existing != null && existing['status'] == 'DOWNLOADED') {
      final rawPath = existing['path'];
      final String? path = rawPath is String ? rawPath : null;
      // A relinked file may live outside the app music folder. Only a record
      // marked DOWNLOADED may reuse its path; a failed or paused record must
      // not turn another existing file into a finished download.
      if (path != null && path.trim().isNotEmpty) {
        final file = File(path);
        final exists = await file.exists();
        if (exists) {
          await _updateSongMetadata(id, {...song, 'status': 'DOWNLOADED'});
          _downloadNext();
          return;
        }
      }
    }
    // Execute download process
    final token = await _downloadStart(song);
    if (token == null) return;
    final epoch = _downloadEpoch;
    final cancelCompleter = Completer<void>();
    _downloadCancelSignals[id] = cancelCompleter;
    final run = _downloadSong(song, token, epoch, cancelCompleter.future);
    _downloadRuns[id] = run;
    try {
      await run;
    } finally {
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
    _downloadQueue.removeWhere((item) => item['videoId'] == videoId);
    if (isActive) {
      _cancelDownloadActivity(videoId);
      _activeDownloads.remove(videoId);
      _downloadTokens.remove(videoId);
    }
    await _updateSongMetadata(videoId, {'status': 'PAUSED', 'error': null});
    _downloadNext();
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
    await downloadSong(source);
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
    IOSink? partSink;
    bool isCurrent() => _downloadEpoch == epoch && _downloadTokens[id] == token;
    Future<void> writeMetadata(Map<String, dynamic> metadata) async {
      if (!isCurrent()) throw DownloadCanceledException();
      await _updateSongMetadata(id, metadata);
    }

    try {
      await writeMetadata({...song, 'status': 'DOWNLOADING', 'error': null});
      _startTrackingProgress(id);

      if (!(await GetIt.I<FileStorage>().requestPermissions())) {
        throw Exception('Storage permissions not granted.');
      }

      final testSource = debugTransferSource;
      AudioOnlyStreamInfo? audioSource;
      final int total;
      if (testSource != null) {
        total = testSource.totalBytes;
      } else {
        final info = await _getSongInfo(
          id,
          quality: GetIt.I<SettingsManager>().downloadQuality.name
              .toLowerCase(),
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
      Uint8List? existingBytes;
      if (await partFile.exists()) {
        final length = await partFile.length();
        if (length > 0 && length <= total) {
          existingBytes = await partFile.readAsBytes();
        } else if (length > total) {
          await partFile.delete();
        }
      }
      if (existingBytes == null || existingBytes.length < total) {
        partSink = partFile.openWrite(
          mode: existingBytes == null || existingBytes.isEmpty
              ? FileMode.write
              : FileMode.append,
        );
      }

      final bytes = await DownloadTransfer.downloadWithRetry(
        totalBytes: total,
        initialBytes: existingBytes,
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
        onChunk: (data) async {
          partSink?.add(data);
          await partSink?.flush();
        },
        onProgress: (receivedBytes) {
          _updateTrackingProgress(id, (receivedBytes / total).clamp(0.0, 1.0));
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
      await partSink?.flush();
      await partSink?.close();
      partSink = null;
      _ensureActive(song, token);

      final file = await GetIt.I<FileStorage>().saveMusic(bytes, song);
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
        // The size is checked before tags are added, inside saveMusic.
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
      try {
        await partSink?.close();
      } catch (_) {}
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
    if (_downloadQueue.isNotEmpty &&
        _activeDownloads.length < maxConcurrentDownloads) {
      downloadSong(_downloadQueue.removeFirst());
    }
  }

  Future<void> _deleteSongInstance(Map song) async {
    final rawId = song['videoId'];
    if (rawId == null) return;
    final id = rawId.toString();
    if (id.isEmpty) return;
    song['videoId'] = id;
    _pausedDownloads.remove(id);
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
  }

  Future<void> deleteAllSongs() async {
    final songs = _box.values.whereType<Map>().toList();
    for (final song in songs) {
      await _deleteSongInstance(song);
    }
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

  Future<void> downloadPlaylist(Map playlist) async {
    List songs = playlist['isPredefined'] == false
        ? playlist['songs']
        : await _getSongs(
            playlistId: playlist['playlistId'],
            maxContinuations: playlist['type'] == 'ARTIST' ? 0 : 50,
          );
    int timestamp = DateTime.now().millisecondsSinceEpoch;
    for (Map song in songs) {
      downloadSong({
        ...song,
        'playlists': {
          playlist['playlistId']: {
            'title': playlist['title'],
            'timestamp': timestamp++,
          },
        },
      }); // Queue each song download
    }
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
