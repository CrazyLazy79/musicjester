import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

class _FakeFileStorage implements FileStorage {
  _FakeFileStorage(this.musicPath);

  @override
  final String musicPath;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory musicDir;
  late DownloadManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-storage-test');
    musicDir = Directory('${tempDir.path}/Music');
    await musicDir.create(recursive: true);
    await GetIt.I.reset();
    GetIt.I.registerSingleton<FileStorage>(_FakeFileStorage(musicDir.path));
    Hive.init(tempDir.path);
    manager = await DownloadManager.create();
  });

  tearDown(() async {
    await Hive.close();
    await GetIt.I.reset();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<File> makeFile(String name, int bytes) async {
    final file = File('${musicDir.path}/$name');
    await file.writeAsBytes(List<int>.filled(bytes, 1));
    return file;
  }

  test('adds the size of downloaded files that still exist', () async {
    final one = await makeFile('one.m4a', 100);
    final two = await makeFile('two.m4a', 250);
    final other = await makeFile('other.m4a', 500);

    await manager.setDownloads({
      'one': {
        'videoId': 'one',
        'title': 'One',
        'status': 'DOWNLOADED',
        'path': one.path,
      },
      'two': {
        'videoId': 'two',
        'title': 'Two',
        'status': 'DOWNLOADED',
        'path': two.path,
      },
      'other': {
        'videoId': 'other',
        'title': 'Other',
        'status': 'FAILED',
        'path': other.path,
      },
      'missing': {
        'videoId': 'missing',
        'title': 'Missing',
        'status': 'DOWNLOADED',
        'path': '${tempDir.path}/gone.m4a',
      },
    });
    await manager.reInit();

    expect(await manager.totalDownloadedBytes(), 350);
  });

  test('deletes several downloads and their files', () async {
    final one = await makeFile('one.m4a', 10);
    final two = await makeFile('two.m4a', 20);
    final keep = await makeFile('keep.m4a', 30);

    await manager.setDownloads({
      'one': {
        'videoId': 'one',
        'title': 'One',
        'status': 'DOWNLOADED',
        'path': one.path,
        'playlists': {
          DownloadManager.songsPlaylistId: {
            'id': DownloadManager.songsPlaylistId,
          },
          'other': {'id': 'other'},
        },
      },
      'two': {
        'videoId': 'two',
        'title': 'Two',
        'status': 'DOWNLOADED',
        'path': two.path,
        'playlists': {
          DownloadManager.songsPlaylistId: {
            'id': DownloadManager.songsPlaylistId,
          },
        },
      },
      'keep': {
        'videoId': 'keep',
        'title': 'Keep',
        'status': 'DOWNLOADED',
        'path': keep.path,
      },
    });
    await manager.reInit();

    await manager.deleteDownloads(['one', 'two', 'not-there']);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(manager.getDownload('one'), isNull);
    expect(manager.getDownload('two'), isNull);
    expect(manager.getDownload('keep'), isNotNull);
    expect(await one.exists(), isFalse);
    expect(await two.exists(), isFalse);
    expect(await keep.exists(), isTrue);
    expect(manager.downloadsNotifier.value.length, 1);
    expect(await manager.totalDownloadedBytes(), 30);
  });

  test('does not delete download files outside the music folder', () async {
    final outside = File('${tempDir.path}/outside.m4a');
    await outside.writeAsBytes([1, 2, 3]);
    await manager.setDownloads({
      'outside': {
        'videoId': 'outside',
        'title': 'Outside',
        'status': 'DOWNLOADED',
        'path': outside.path,
        'playlists': {
          DownloadManager.songsPlaylistId: {
            'id': DownloadManager.songsPlaylistId,
          },
        },
      },
    });

    await manager.deleteDownloads(['outside']);

    expect(manager.getDownload('outside'), isNull);
    expect(await outside.exists(), isTrue);
  });

  test('deleteSong handles missing and malformed records', () async {
    expect(await manager.deleteSong(key: 'missing'), 'Song not found.');

    await manager.setDownloads({
      'legacy': {
        'videoId': 'legacy',
        'title': 'Legacy record',
        'status': 'DELETED',
      },
    });

    await manager.deleteSong(key: 'legacy');
    expect(manager.getDownload('legacy'), isNull);
  });

  test('deleteSong does not report success for a playlist it is not in',
      () async {
    final file = await makeFile('keep.m4a', 10);
    await manager.setDownloads({
      'keep': {
        'videoId': 'keep',
        'title': 'Keep',
        'status': 'DOWNLOADED',
        'path': file.path,
        'playlists': {
          DownloadManager.songsPlaylistId: {
            'id': DownloadManager.songsPlaylistId,
          },
        },
      },
    });
    await manager.reInit();

    final result = await manager.deleteSong(key: 'keep', playlistId: 'other');

    expect(result, isNot('Song deleted successfully.'));
    expect(manager.getDownload('keep'), isNotNull);
    expect(await file.exists(), isTrue);
  });

  test('does not delete a symlinked file outside the music folder', () async {
    if (Platform.isWindows) return;
    final outside = File('${tempDir.path}/outside.m4a');
    await outside.writeAsBytes([1, 2, 3]);
    final link = Link('${musicDir.path}/link.m4a');
    try {
      await link.create(outside.path);
    } on FileSystemException {
      return;
    }
    await manager.setDownloads({
      'linked': {
        'videoId': 'linked',
        'title': 'Linked',
        'status': 'DOWNLOADED',
        'path': link.path,
        'playlists': {
          DownloadManager.songsPlaylistId: {
            'id': DownloadManager.songsPlaylistId,
          },
        },
      },
    });
    await manager.reInit();

    await manager.deleteDownloads(['linked']);

    expect(manager.getDownload('linked'), isNull);
    expect(await outside.exists(), isTrue);
  });

  test('formats download sizes in a short form', () {
    expect(formatDownloadSize(0), '0 B');
    expect(formatDownloadSize(1023), '1023 B');
    expect(formatDownloadSize(1024), '1 KB');
    expect(formatDownloadSize(1536), '1.5 KB');
    expect(formatDownloadSize(15 * 1024 * 1024), '15 MB');
  });
}
