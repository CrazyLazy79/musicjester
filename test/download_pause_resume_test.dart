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
    await _waitFor(
      () async => manager.getDownload(id)?['status'] == 'DOWNLOADING',
    );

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
    await _waitFor(
      () async => manager.getDownload('q3')?['status'] == 'QUEUED',
    );
    expect(manager.getDownloadQueue().map((song) => song['videoId']), ['q3']);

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
    expect(File('${musicDir.path}/.partials/q0.part').existsSync(), true);
  });

  test('a failed record does not reuse another existing file', () async {
    final other = File('${musicDir.path}/Other.m4a');
    await other.writeAsBytes(data);
    final starts = <int>[];
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        starts.add(start);
        return Stream<List<int>>.value(data.sublist(start, end));
      },
    );
    await manager.setDownloads({
      'retry': {
        'videoId': 'retry',
        'title': 'Retry Song',
        'status': 'FAILED',
        'path': other.path,
      },
    });
    await manager.reInit();

    await manager.downloadSong(manager.getDownload('retry')!);

    expect(starts, [0]);
    expect(manager.getDownload('retry')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('retry')!['path'], isNot(other.path));
  });

  test('duplicate download calls do not leak active slots', () async {
    final controllers = <StreamController<List<int>>>[];
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        final controller = StreamController<List<int>>();
        controllers.add(controller);
        return controller.stream;
      },
    );
    final song = {'videoId': 'dup', 'title': 'Dup Song'};
    final first = manager.downloadSong(song);
    final second = manager.downloadSong(song);
    await _waitFor(() async => controllers.length == 1);
    expect(manager.getDownload('dup')?['status'], 'DOWNLOADING');
    controllers.first.add(data);
    await controllers.first.close();
    await Future.wait([first, second]);
    expect(manager.getDownload('dup')!['status'], 'DOWNLOADED');

    final next = [
      for (var i = 0; i < 3; i++)
        {'videoId': 'n$i', 'title': 'Next $i'},
    ];
    final runs = [for (final item in next) manager.downloadSong(item)];
    await _waitFor(() async {
      return manager.getDownload('n0')?['status'] == 'DOWNLOADING' &&
          manager.getDownload('n1')?['status'] == 'DOWNLOADING' &&
          manager.getDownload('n2')?['status'] == 'DOWNLOADING';
    });
    expect(manager.getDownloadQueue(), isEmpty);
    for (var i = 0; i < 3; i++) {
      await manager.pauseDownload('n$i');
    }
    for (final controller in controllers.skip(1)) {
      await controller.close();
    }
    await Future.wait(runs);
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

  test('pause and resume cancel a stalled stream without waiting', () async {
    const id = 'stalled-song';
    final stalled = StreamController<List<int>>();
    var calls = 0;
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        calls++;
        if (calls == 1) return stalled.stream;
        return Stream<List<int>>.value(data.sublist(start, end));
      },
    );

    final firstRun = manager.downloadSong({
      'videoId': id,
      'title': 'Stalled Song',
    });
    await _waitFor(
      () async => manager.getDownload(id)?['status'] == 'DOWNLOADING',
    );
    await _waitFor(() async => calls == 1);

    await manager.pauseDownload(id);
    // The stalled stream has not sent any bytes. Pause must still end the run.
    await firstRun.timeout(const Duration(seconds: 1));
    expect(manager.getDownload(id)!['status'], 'PAUSED');

    await manager.resumeDownload(manager.getDownload(id)!);
    expect(manager.getDownload(id)!['status'], 'DOWNLOADED');
    final saved = File(manager.getDownload(id)!['path']);
    expect(await saved.readAsBytes(), data);
    await stalled.close();
  });

  test('deleting an active stalled download removes its part file', () async {
    const id = 'delete-stalled';
    final stalled = StreamController<List<int>>();
    var calls = 0;
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        calls++;
        return stalled.stream;
      },
    );

    final run = manager.downloadSong({
      'videoId': id,
      'title': 'Delete Stalled',
    });
    await _waitFor(
      () async => manager.getDownload(id)?['status'] == 'DOWNLOADING',
    );
    await _waitFor(() async => calls == 1);
    final partFile = File('${musicDir.path}/.partials/$id.part');
    await _waitFor(() async => await partFile.exists());

    await manager.deleteDownloads([id]).timeout(const Duration(seconds: 1));
    await run.timeout(const Duration(seconds: 1));

    expect(manager.getDownload(id), isNull);
    expect(await partFile.exists(), false);
    await stalled.close();
  });

  test('reuses a relinked download outside the music folder', () async {
    final externalDir = Directory('${tempDir.path}/Other');
    await externalDir.create();
    final externalFile = File('${externalDir.path}/Relinked.m4a');
    await externalFile.writeAsBytes(data);
    await manager.setDownloads({
      'relink-song': {
        'videoId': 'relink-song',
        'title': 'Relinked',
        'status': 'DOWNLOADED',
        'path': externalFile.path,
      },
    });
    await manager.reInit();
    manager.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) => throw StateError('must not download again'),
    );

    await manager.downloadSong({'videoId': 'relink-song', 'title': 'Relinked'});

    expect(manager.getDownload('relink-song')!['status'], 'DOWNLOADED');
    expect(manager.getDownload('relink-song')!['path'], externalFile.path);
    expect(await File('${musicDir.path}/Relinked.m4a').exists(), false);
  });

  test('cleanup ignores unsafe download keys and outside files', () async {
    final outsidePart = File('${tempDir.path}/outside.part');
    final outsideFile = File('${tempDir.path}/keep.m4a');
    await outsidePart.writeAsBytes([1]);
    await outsideFile.writeAsBytes([2]);

    await manager.cleanupUnusedDownloadFiles(
      oldDownloads: {
        '../../outside': {'videoId': '../../outside'},
        'bad': {'videoId': 'bad', 'path': outsideFile.path},
      },
      newDownloads: {},
    );

    expect(await outsidePart.exists(), true);
    expect(await outsideFile.exists(), true);
  });
}
