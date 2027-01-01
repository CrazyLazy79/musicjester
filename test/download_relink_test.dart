import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DownloadManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-relink-test');
    Hive.init(tempDir.path);
    manager = await DownloadManager.create();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('links missing downloads from a chosen folder', () async {
    final folder = Directory('${tempDir.path}/Restored Music');
    await Directory('${folder.path}/Album').create(recursive: true);
    final one = File('${folder.path}/Album/Song One.m4a');
    final two = File('${folder.path}/Song Two.m4a');
    final backslash = File('${folder.path}/Backslashdot.m4a');
    final windows = File('${folder.path}/WinSong.m4a');
    final ok = File('${tempDir.path}/Ok.m4a');
    for (final file in [one, two, backslash, windows, ok]) {
      await file.writeAsBytes([1, 2, 3]);
    }

    await manager.setDownloads({
      'deleted': {
        'videoId': 'deleted',
        'title': 'Song One',
        'status': 'DELETED',
        'path': '/gone/Music/Song One.m4a',
      },
      'failed': {
        'videoId': 'failed',
        'title': 'Song Two',
        'status': 'FAILED',
      },
      'weird': {
        'videoId': 'weird',
        'title': 'Back\\slash.dot',
        'status': 'DELETED',
      },
      'windows': {
        'videoId': 'windows',
        'title': 'Win Song',
        'status': 'DELETED',
        'path': r'C:\Users\me\Music\WinSong.m4a',
      },
      'missing': {
        'videoId': 'missing',
        'title': 'Gone',
        'status': 'DELETED',
        'path': '/gone/Music/Gone.m4a',
      },
      'ok': {
        'videoId': 'ok',
        'title': 'Ok',
        'status': 'DOWNLOADED',
        'path': ok.path,
      },
      'broken': 'not a map',
    });
    await manager.reInit();

    final updates = await manager.findRelinkUpdates(folder.path);
    final count = await manager.applyRelinkUpdates(updates);
    expect(count, 4);
    await manager.reInit();

    expect(manager.getDownload('deleted')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('deleted')!['path'], one.path);
    expect(manager.getDownload('failed')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('failed')!['path'], two.path);
    expect(manager.getDownload('weird')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('weird')!['path'], backslash.path);
    expect(manager.getDownload('windows')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('windows')!['path'], windows.path);

    expect(manager.getDownload('missing')!['status'], 'DELETED');
    expect(manager.getDownload('ok')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('ok')!['path'], ok.path);
    expect(manager.missingDownloadCount, 1);
    expect(manager.downloadsNotifier.value.length, 6);
  });

  test('returns zero for a folder that does not exist', () async {
    final updates = await manager.findRelinkUpdates(
      '${tempDir.path}/not-there',
    );
    expect(updates, isEmpty);
  });

  test('fixes a record whose videoId differs from its key', () async {
    await manager.setDownloads({
      'key-id': {
        'videoId': 'other-id',
        'title': 'Song',
        'status': 'FAILED',
      },
    });
    await manager.reInit();

    expect(manager.getDownload('key-id')!['videoId'], 'key-id');
  });

  test('does not link a file name that appears twice in the folder', () async {
    final folder = Directory('${tempDir.path}/Duplicates');
    await Directory('${folder.path}/A').create(recursive: true);
    await Directory('${folder.path}/B').create(recursive: true);
    await File('${folder.path}/A/Dup.m4a').writeAsBytes([1]);
    await File('${folder.path}/B/Dup.m4a').writeAsBytes([2]);
    await manager.setDownloads({
      'dup': {'videoId': 'dup', 'title': 'Dup', 'status': 'DELETED'},
    });
    await manager.reInit();

    final updates = await manager.findRelinkUpdates(folder.path);
    expect(updates, isEmpty);
  });

  test('does not link two songs to the same file', () async {
    final folder = Directory('${tempDir.path}/Shared');
    await folder.create(recursive: true);
    await File('${folder.path}/Same.m4a').writeAsBytes([1]);
    await manager.setDownloads({
      'one': {'videoId': 'one', 'title': 'Same', 'status': 'DELETED'},
      'two': {'videoId': 'two', 'title': 'Same', 'status': 'DELETED'},
    });
    await manager.reInit();

    final updates = await manager.findRelinkUpdates(folder.path);
    expect(updates, isEmpty);
  });

  test('applyRelinkUpdates keeps changes made after the scan', () async {
    final folder = Directory('${tempDir.path}/Stale');
    await folder.create(recursive: true);
    final file = File('${folder.path}/Song.m4a');
    await file.writeAsBytes([1]);
    await manager.setDownloads({
      'song': {
        'videoId': 'song',
        'title': 'Song',
        'status': 'DELETED',
        'playlists': {
          'P1': {'title': 'Old'},
        },
      },
    });
    await manager.reInit();

    final updates = await manager.findRelinkUpdates(folder.path);
    expect(updates.length, 1);
    final stored = Map<String, dynamic>.from(
      manager.getDownload('song') as Map,
    );
    stored['playlists'] = {
      'P1': {'title': 'New'},
      'P2': {'title': 'Added'},
    };
    await Hive.box('DOWNLOADS').put('song', stored);

    final applied = await manager.applyRelinkUpdates(updates);
    expect(applied, 1);
    final after = manager.getDownload('song')!;
    expect(after['status'], 'DOWNLOADED');
    expect(after['path'], file.path);
    expect((after['playlists'] as Map)['P2']['title'], 'Added');
  });
}
