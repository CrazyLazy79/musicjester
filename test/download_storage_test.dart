import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DownloadManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-storage-test');
    Hive.init(tempDir.path);
    manager = await DownloadManager.create();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<File> makeFile(String name, int bytes) async {
    final file = File('${tempDir.path}/$name');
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

  test('formats download sizes in a short form', () {
    expect(formatDownloadSize(0), '0 B');
    expect(formatDownloadSize(1023), '1023 B');
    expect(formatDownloadSize(1024), '1 KB');
    expect(formatDownloadSize(1536), '1.5 KB');
    expect(formatDownloadSize(15 * 1024 * 1024), '15 MB');
  });
}
