import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

class _FakeFileStorage implements FileStorage {
  _FakeFileStorage(this.musicPath);

  @override
  final String musicPath;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<File?> saveMusic(
    List<int> data,
    Map song, {
    extension = 'm4a',
  }) async {
    final name = sanitizeSongFileName(song['title']?.toString() ?? '');
    final file = File('$musicPath/$name.$extension');
    await file.writeAsBytes(data, flush: true);
    return file;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _FakeSettingsManager implements SettingsManager {
  @override
  AudioQuality get downloadQuality => AudioQuality.high;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

/// Polls [condition] until it is true or [timeout] ends.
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

  // A small valid WebM header, then 12 data bytes.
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
    tempDir = await Directory.systemTemp.createTemp('mj-pause-test');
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

  test('pauses an active download and resumes from the saved bytes', () async {
    const id = 'pause-song';
    final song = {'videoId': id, 'title': 'Pause Song'};
    final firstStream = StreamController<List<int>>();
    final starts = <int>[];
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        starts.add(start);
        if (starts.length == 1) return firstStream.stream;
        return Stream<List<int>>.value(data.sublist(start, end));
      },
    );

    final partFile = File('${musicDir.path}/.partials/$id.part');
    final firstRun = manager.downloadSong(song);
    await _waitFor(() async => manager.getDownload(id)?['status'] == 'DOWNLOADING');

    firstStream.add(data.sublist(0, 4));
    await _waitFor(
      () async => await partFile.exists() && await partFile.length() == 4,
    );
    expect(manager.getDownload(id)!['status'], 'DOWNLOADING');
    expect(await partFile.readAsBytes(), data.sublist(0, 4));

    await manager.pauseDownload(id);
    expect(manager.getDownload(id)!['status'], 'PAUSED');

    // The next chunk finds the paused token and ends the first run.
    firstStream.add(data.sublist(4, 8));
    await firstRun;
    await firstStream.close();

    expect(starts, [0]);
    expect(manager.getDownload(id)!['status'], 'PAUSED');
    expect(manager.getProgressNotifier(id), isNull);
    expect(await partFile.exists(), true);
    expect(await partFile.length(), 4);

    await manager.resumeDownload(manager.getDownload(id)!);

    expect(starts, [0, 4]);
    expect(manager.getDownload(id)!['status'], 'DOWNLOADED');
    final saved = File(manager.getDownload(id)!['path']);
    expect(await saved.readAsBytes(), data);
    expect(await partFile.exists(), false);
  });

  test('pauses a queued download and removes it from the queue', () async {
    final controllers = <StreamController<List<int>>>[];
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        final controller = StreamController<List<int>>();
        controllers.add(controller);
        return controller.stream;
      },
    );

    final songs = [
      for (var i = 0; i < 4; i++) {'videoId': 'q$i', 'title': 'Queued $i'},
    ];
    final runs = [for (final song in songs) manager.downloadSong(song)];

    // Three downloads can run at the same time. The fourth one waits.
    await _waitFor(() async => manager.getDownload('q3')?['status'] == 'QUEUED');
    expect(
      manager.getDownloadQueue().map((song) => song['videoId']),
      ['q3'],
    );

    await manager.pauseDownload('q3');
    expect(manager.getDownload('q3')!['status'], 'PAUSED');
    expect(manager.getDownloadQueue(), isEmpty);

    // Stop the three active downloads so the test ends cleanly.
    for (var i = 0; i < 3; i++) {
      await manager.pauseDownload('q$i');
    }
    for (final controller in controllers) {
      await controller.close();
    }
    await Future.wait(runs);

    for (var i = 0; i < 4; i++) {
      expect(manager.getDownload('q$i')!['status'], 'PAUSED');
    }
    expect(
      File('${musicDir.path}/.partials/q0.part').existsSync(),
      true,
    );
  });

  test('does not change a download that already finished', () async {
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) =>
          Stream<List<int>>.value(data.sublist(start, end)),
    );

    await manager.downloadSong({'videoId': 'done', 'title': 'Done Song'});
    expect(manager.getDownload('done')!['status'], 'DOWNLOADED');

    await manager.pauseDownload('done');
    expect(manager.getDownload('done')!['status'], 'DOWNLOADED');
  });

  test('marks an interrupted download as paused after a restart', () async {
    final partFile = File('${musicDir.path}/.partials/restart.part');
    await partFile.parent.create(recursive: true);
    await partFile.writeAsBytes(data.sublist(0, 4));

    await manager.setDownloads({
      'restart': {
        'videoId': 'restart',
        'title': 'Restart Song',
        'status': 'DOWNLOADING',
      },
    });
    await manager.reInit();

    expect(manager.getDownload('restart')!['status'], 'PAUSED');
    expect(await partFile.length(), 4);

    final starts = <int>[];
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        starts.add(start);
        return Stream<List<int>>.value(data.sublist(start, end));
      },
    );

    await manager.resumeDownload(manager.getDownload('restart')!);

    expect(starts, [4]);
    expect(manager.getDownload('restart')!['status'], 'DOWNLOADED');
    final saved = File(manager.getDownload('restart')!['path']);
    expect(await saved.readAsBytes(), data);
    expect(await partFile.exists(), false);
  });
}
