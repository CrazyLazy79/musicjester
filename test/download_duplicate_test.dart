import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/song_identity.dart';
import 'package:hive_flutter/hive_flutter.dart';

class _FakeFileStorage implements FileStorage {
  _FakeFileStorage(this.musicPath);

  @override
  final String musicPath;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<File?> saveMusic(List<int> data, Map song, {extension = 'm4a'}) async {
    final name = sanitizeSongFileName(song['title']?.toString() ?? '');
    final file = File('$musicPath/$name.$extension');
    await file.writeAsBytes(data, flush: true);
    return file;
  }

  @override
  Future<Uint8List?> fetchCoverArt(
    Map song, {
    Duration timeout = FileStorage.coverFetchTimeout,
  }) async => null;

  @override
  Future<File?> saveDownloadedFile(
    File partFile,
    Map song, {
    required int expectedBytes,
    Uint8List? coverArt,
    String extension = 'm4a',
  }) async {
    if (await partFile.length() != expectedBytes) return null;
    final base = sanitizeSongFileName(song['title']?.toString() ?? '');
    var number = 0;
    late File file;
    do {
      final name = number == 0 ? base : '$base($number)';
      file = File('$musicPath/$name.$extension');
      number++;
    } while (await file.exists());
    return partFile.rename(file.path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsManager implements SettingsManager {
  @override
  AudioQuality get downloadQuality => AudioQuality.high;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _FakeLocalMusicService(this.songs);

  @override
  final List<Map<String, dynamic>> songs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _CountingLocalMusicService(this._songs);

  List<Map<String, dynamic>> _songs;
  int songsReads = 0;

  @override
  List<Map<String, dynamic>> get songs {
    songsReads++;
    return _songs;
  }

  void replaceSongs(List<Map<String, dynamic>> songs) {
    _songs = songs;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _waitFor(
  Future<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Condition was not met in time.');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A small valid WebM header, then data bytes.
  final data = Uint8List.fromList([
    0x1A,
    0x45,
    0xDF,
    0xA3,
    ...List<int>.generate(12, (i) => i + 1),
  ]);

  late Directory tempDir;
  late Directory musicDir;
  late DownloadManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-duplicate-test');
    musicDir = Directory('${tempDir.path}/Music');
    await musicDir.create(recursive: true);
    Hive.init('${tempDir.path}/hive');
    await GetIt.I.reset();
    GetIt.I.registerSingleton<FileStorage>(_FakeFileStorage(musicDir.path));
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    manager = await DownloadManager.create();
  });

  tearDown(() async {
    await Hive.close();
    await GetIt.I.reset();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('finds a downloaded copy by id or by title and artist', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    await manager.downloadSong({
      'videoId': 'yt-1',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    });
    final path = manager.getDownload('yt-1')!['path'] as String;

    final byId = manager.findDuplicate({
      'videoId': 'yt-1',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    });
    expect(byId?.kind, DownloadDuplicateKind.downloads);
    expect(byId?.path, path);

    final bySong = manager.findDuplicate({
      'videoId': 'yt-2',
      'title': '  blue   moon ',
      'subtitle': 'The Tests • Album • 2:00',
    });
    expect(bySong?.kind, DownloadDuplicateKind.downloads);
    expect(bySong?.path, path);
    expect(bySong?.videoId, 'yt-1');

    var opens = 0;
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        opens++;
        return Stream<List<int>>.value(data.sublist(start));
      },
    );
    await manager.downloadSong({
      'videoId': 'yt-2',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    });

    expect(opens, 0);
    expect(manager.getDownload('yt-2'), isNull);
    expect(manager.downloads.length, 1);
  });

  test(
    'findExistingCopy returns only an existing download or local copy',
    () async {
      manager.debugTransferSource = (
        totalBytes: data.length,
        openStream: (start, end) =>
            Stream<List<int>>.value(data.sublist(start)),
      );
      await manager.downloadSong({
        'videoId': 'yt-existing',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
      });
      final path = manager.getDownload('yt-existing')!['path'] as String;
      final request = {
        'videoId': 'yt-other',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
      };

      final copy = manager.findExistingCopy(request);
      expect(copy?.kind, DownloadDuplicateKind.downloads);
      expect(copy?.path, path);
      expect(copy?.videoId, 'yt-existing');

      // An active download is not an offline copy.
      final controller = StreamController<List<int>>();
      manager.debugTransferSource = (
        totalBytes: data.length,
        openStream: (start, end) => controller.stream,
      );
      final active = manager.downloadSong({
        'videoId': 'yt-active',
        'title': 'Active Song',
        'artists': [
          {'name': 'The Tests'},
        ],
      });
      await _waitFor(
        () async =>
            manager.getDownload('yt-active')?['status'] == 'DOWNLOADING',
      );
      expect(
        manager.findExistingCopy({
          'videoId': 'yt-new',
          'title': 'Active Song',
          'artists': [
            {'name': 'The Tests'},
          ],
        }),
        isNull,
      );
      controller.add(data);
      await controller.close();
      await active;
    },
  );

  test('does not match untagged songs by title only or local albums', () {
    expect(songDuplicateKey({'title': 'Same Title'}), isNull);
    expect(
      songDuplicateKey({
        'title': 'Same Title',
        'local': true,
        'filePath': '/music/same.mp3',
        'albumName': 'Album Name',
        'subtitle': 'Album Name',
      }),
      isNull,
    );
    expect(
      songDuplicateKey({'title': 'Same Title', 'artist': 'Artist'}),
      'song:same title|artist',
    );
  });

  test('keeps songs that share a title but have different artists', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    await manager.downloadSong({
      'videoId': 'yt-1',
      'title': 'Same Title',
      'artists': [
        {'name': 'Artist One'},
      ],
    });

    expect(
      manager.findDuplicate({
        'videoId': 'yt-2',
        'title': 'Same Title',
        'artists': [
          {'name': 'Artist Two'},
        ],
      }),
      isNull,
    );
  });

  test('finds a local file and does not download a second copy', () async {
    final localFile = File('${tempDir.path}/local/My Local Song.mp3');
    await localFile.parent.create(recursive: true);
    await localFile.writeAsBytes(data);
    GetIt.I.registerSingleton<LocalMusicService>(
      _FakeLocalMusicService([
        {
          'videoId': 'local:1',
          'title': 'My Local Song',
          'artist': 'Local Artist',
          'filePath': localFile.path,
          'subtitle': 'Local Artist',
        },
      ]),
    );
    final request = {
      'videoId': 'yt-local',
      'title': 'my local song',
      'artists': [
        {'name': 'local artist'},
      ],
    };

    final duplicate = manager.findDuplicate(request);
    expect(duplicate?.kind, DownloadDuplicateKind.localFiles);
    expect(duplicate?.path, localFile.path);

    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (_, _) => throw StateError('must not download'),
    );
    await manager.downloadSong(request);
    expect(manager.getDownload('yt-local'), isNull);
    expect(manager.downloads, isEmpty);

    await localFile.delete();
    expect(manager.findDuplicate(request), isNull);
  });

  test('caches local song lookups until local music changes', () async {
    final localFile = File('${tempDir.path}/local/My Local Song.mp3');
    await localFile.parent.create(recursive: true);
    await localFile.writeAsBytes(data);
    final songs = [
      {
        'videoId': 'local:1',
        'title': 'My Local Song',
        'artist': 'Local Artist',
        'filePath': localFile.path,
      },
    ];
    final local = _CountingLocalMusicService(songs);
    GetIt.I.registerSingleton<LocalMusicService>(local);
    final first = {
      'videoId': 'yt-a',
      'title': 'My Local Song',
      'artists': [
        {'name': 'Local Artist'},
      ],
    };
    final second = {
      'videoId': 'yt-b',
      'title': 'My Local Song',
      'artists': [
        {'name': 'Local Artist'},
      ],
    };

    expect(
      manager.findDuplicate(first)?.kind,
      DownloadDuplicateKind.localFiles,
    );
    expect(
      manager.findExistingCopy(second)?.kind,
      DownloadDuplicateKind.localFiles,
    );
    expect(local.songsReads, 1);

    final otherFile = File('${tempDir.path}/local/Other Song.mp3');
    await otherFile.writeAsBytes(data);
    local.replaceSongs([
      ...songs,
      {
        'videoId': 'local:2',
        'title': 'Other Song',
        'artist': 'Other Artist',
        'filePath': otherFile.path,
      },
    ]);
    expect(
      manager.findDuplicate({
        'videoId': 'yt-c',
        'title': 'Other Song',
        'artists': [
          {'name': 'Other Artist'},
        ],
      })?.kind,
      DownloadDuplicateKind.localFiles,
    );
    expect(local.songsReads, 2);

    final replacement = _CountingLocalMusicService([]);
    GetIt.I.unregister<LocalMusicService>();
    GetIt.I.registerSingleton<LocalMusicService>(replacement);
    expect(manager.findDuplicate(first), isNull);
    expect(manager.findDuplicate(second), isNull);
    expect(replacement.songsReads, 1);

    local.replaceSongs(songs);
    expect(manager.findDuplicate(first), isNull);
    expect(replacement.songsReads, 1);
  });

  test('cached download lookup sees a deleted file', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    final song = {
      'videoId': 'yt-cached',
      'title': 'Cached Song',
      'artists': [
        {'name': 'The Tests'},
      ],
    };
    await manager.downloadSong(song);
    final path = manager.getDownload('yt-cached')!['path'] as String;

    expect(manager.findDuplicate(song)?.kind, DownloadDuplicateKind.downloads);
    expect(manager.findDuplicate(song)?.path, path);

    await File(path).delete();
    expect(manager.findDuplicate(song), isNull);
  });

  test('matches by id and song key in box order', () async {
    final firstFile = File('${musicDir.path}/first.m4a');
    final secondFile = File('${musicDir.path}/second.m4a');
    await firstFile.writeAsBytes(data);
    await secondFile.writeAsBytes(data);
    await manager.setDownloads({
      'a-key-only': {
        'videoId': 'yt-key-only',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
        'status': 'DOWNLOADED',
        'path': firstFile.path,
      },
      'b-id-match': {
        'videoId': 'yt-query',
        'title': 'Other Song',
        'artists': [
          {'name': 'Other Artist'},
        ],
        'status': 'DOWNLOADED',
        'path': secondFile.path,
      },
    });

    final duplicate = manager.findDuplicate({
      'videoId': 'yt-query',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    });
    expect(duplicate?.kind, DownloadDuplicateKind.downloads);
    expect(duplicate?.videoId, 'yt-key-only');
    expect(duplicate?.path, firstFile.path);
  });

  test('cache updates after a status write or relink', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    final song = {
      'videoId': 'yt-status',
      'title': 'Status Song',
      'artists': [
        {'name': 'The Tests'},
      ],
    };
    await manager.downloadSong(song);
    final buildsBefore = manager.debugDuplicateIndexBuilds;
    expect(manager.findDuplicate(song)?.kind, DownloadDuplicateKind.downloads);
    expect(manager.findDuplicate(song)?.kind, DownloadDuplicateKind.downloads);
    expect(manager.debugDuplicateIndexBuilds, buildsBefore + 1);

    await manager.updateStatus('yt-status', 'FAILED');
    expect(manager.findDuplicate(song), isNull);
    expect(manager.debugDuplicateIndexBuilds, buildsBefore + 2);

    final path = manager.getDownload('yt-status')!['path'] as String;
    await manager.applyRelinkUpdates({
      'yt-status': {'path': path},
    });
    expect(manager.findDuplicate(song)?.kind, DownloadDuplicateKind.downloads);
    expect(manager.debugDuplicateIndexBuilds, buildsBefore + 3);
  });

  test('search index updates after a download and a delete', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    await manager.downloadSong({
      'videoId': 'yt-search',
      'title': 'Silver Lining',
      'artists': [
        {'name': 'The Tests'},
      ],
    });
    expect(
      manager
          .searchDownloadedSongs('silver')
          .map((song) => song['videoId']),
      ['yt-search'],
    );
    expect(manager.searchDownloadedSongs('silver'), hasLength(1));

    await manager.deleteDownloads(['yt-search']);
    expect(manager.searchDownloadedSongs('silver'), isEmpty);
  });

  test('a late refresh ignores a closed box', () async {
    await Hive.box('DOWNLOADS').put('late-refresh', {
      'videoId': 'late-refresh',
      'title': 'Late',
      'status': 'FAILED',
    });
    await Hive.close();
    await Future<void>.delayed(const Duration(milliseconds: 120));
  });

  test('reports an active download and does not start a duplicate', () async {
    final controller = StreamController<List<int>>();
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => controller.stream,
    );
    final first = manager.downloadSong({
      'videoId': 'active',
      'title': 'Active Song',
      'artists': [
        {'name': 'Artist'},
      ],
    });
    await _waitFor(
      () async => manager.getDownload('active')?['status'] == 'DOWNLOADING',
    );

    expect(
      manager.findDuplicate({
        'videoId': 'active',
        'title': 'Active Song',
      })?.kind,
      DownloadDuplicateKind.downloading,
    );
    final other = {
      'videoId': 'other',
      'title': 'Active Song',
      'subtitle': 'Artist • Album',
    };
    expect(
      manager.findDuplicate(other)?.kind,
      DownloadDuplicateKind.downloading,
    );

    await manager.downloadSong(other);
    expect(manager.getDownload('other'), isNull);

    controller.add(data);
    await controller.close();
    await first;
    expect(manager.getDownload('active')?['status'], 'DOWNLOADED');
  });

  test('downloads again when the old file is missing', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );
    final song = {
      'videoId': 'yt-1',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    };
    await manager.downloadSong(song);
    final path = manager.getDownload('yt-1')!['path'] as String;
    await File(path).delete();

    expect(manager.findDuplicate(song), isNull);

    var opens = 0;
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        opens++;
        return Stream<List<int>>.value(data.sublist(start));
      },
    );
    await manager.downloadSong(song);

    expect(opens, 1);
    expect(manager.getDownload('yt-1')?['status'], 'DOWNLOADED');
    expect(File(path).existsSync(), true);
  });

  test('retries a failed download even when a local copy exists', () async {
    final localFile = File('${tempDir.path}/local/Blue Moon.mp3');
    await localFile.parent.create(recursive: true);
    await localFile.writeAsBytes(data);
    GetIt.I.registerSingleton<LocalMusicService>(
      _FakeLocalMusicService([
        {
          'videoId': 'local:1',
          'title': 'Blue Moon',
          'artist': 'The Tests',
          'filePath': localFile.path,
        },
      ]),
    );
    await manager.setDownloads({
      'yt-retry': {
        'videoId': 'yt-retry',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
        'status': 'FAILED',
        'error': 'network',
        'path': '',
        'playlists': {
          'songs': {'title': 'Songs'},
        },
      },
    });
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => Stream<List<int>>.value(data.sublist(start)),
    );

    await manager.restoreDownloads();
    await _waitFor(
      () async => manager.getDownload('yt-retry')?['status'] == 'DOWNLOADED',
    );

    expect(
      File(manager.getDownload('yt-retry')!['path'] as String).existsSync(),
      true,
    );
  });

  test(
    'playlist skips a duplicate and adds the playlist to the old copy',
    () async {
      manager.debugTransferSource = (
        totalBytes: data.length,
        openStream: (start, end) =>
            Stream<List<int>>.value(data.sublist(start)),
      );
      await manager.downloadSong({
        'videoId': 'yt-1',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
      });

      var opens = 0;
      manager.debugTransferSource = (
        totalBytes: data.length,
        openStream: (start, end) {
          opens++;
          return Stream<List<int>>.value(data.sublist(start));
        },
      );
      final result = await manager.downloadPlaylist({
        'playlistId': 'PL-1',
        'title': 'Road Trip',
        'isPredefined': false,
        'songs': [
          {
            'videoId': 'yt-2',
            'title': 'Blue Moon',
            'artists': [
              {'name': 'The Tests'},
            ],
          },
          {
            'videoId': 'yt-3',
            'title': 'New Song',
            'artists': [
              {'name': 'The Tests'},
            ],
          },
        ],
      });

      expect(result.skipped, hasLength(1));
      expect(result.started, 1);
      expect(result.skipped.single.kind, DownloadDuplicateKind.downloads);
      expect(result.skipped.single.path, manager.getDownload('yt-1')!['path']);
      expect(manager.getDownload('yt-2'), isNull);
      await _waitFor(
        () async => manager.getDownload('yt-3')?['status'] == 'DOWNLOADED',
      );
      expect(opens, 1);
      final existingPlaylists =
          manager.getDownload('yt-1')!['playlists'] as Map;
      expect(existingPlaylists.containsKey('PL-1'), true);
      final newPlaylists = manager.getDownload('yt-3')!['playlists'] as Map;
      expect(newPlaylists.containsKey('PL-1'), true);
    },
  );
}
