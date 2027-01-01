import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-file-storage-test');
    Hive.init('${tempDir.path}/hive');
    FileStorage.debugApplicationSupportDirectory = null;
    await GetIt.I.reset();
    final settings = await SettingsManager.create();
    settings.appFolder = tempDir.path;
    GetIt.I.registerSingleton<SettingsManager>(settings);
  });

  tearDown(() async {
    await GetIt.I.reset();
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('path containment rejects outside and parent paths', () {
    final root = '${tempDir.path}/Music';
    expect(FileStorage.isPathWithin(root, '$root/song.m4a'), true);
    expect(FileStorage.isPathWithin(root, '$root/Album/song.m4a'), true);
    expect(FileStorage.isPathWithin(root, '$root/../private.txt'), false);
    expect(FileStorage.isPathWithin(root, '${tempDir.path}/song.m4a'), false);
    expect(FileStorage.isPathWithin(root, root), false);
    expect(FileStorage.isPathWithin('', '$root/song.m4a'), false);
  });

  test('new Linux default folder uses the app support directory', () async {
    if (!Platform.isLinux) return;
    final support = Directory('${tempDir.path}/support');
    FileStorage.debugApplicationSupportDirectory = () async => support;
    addTearDown(() => FileStorage.debugApplicationSupportDirectory = null);
    final settings = GetIt.I<SettingsManager>();
    settings.appFolder = FileStorage.defaultPath;

    final storage = await FileStorage.create();

    final expected = '${support.path}/Music Jester';
    expect(storage.musicPath, '$expected/Music');
    expect(storage.backupPath, '$expected/Back Up');
    expect(settings.appFolder, expected);
    expect(Directory(storage.musicPath).existsSync(), isTrue);
  });

  test('concurrent saves with the same title get different files', () async {
    final storage = await FileStorage.create();
    final dataOne = <int>[0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4];
    final dataTwo = <int>[0x1A, 0x45, 0xDF, 0xA3, 5, 6, 7, 8];

    final files = await Future.wait([
      storage.saveMusic(dataOne, {
        'videoId': 'song-one',
        'title': 'Same Title',
        'thumbnails': const [],
      }),
      storage.saveMusic(dataTwo, {
        'videoId': 'song-two',
        'title': 'Same Title',
        'thumbnails': const [],
      }),
    ]);

    expect(files[0], isNotNull);
    expect(files[1], isNotNull);
    expect(files[0]!.path, isNot(files[1]!.path));
    expect(storage.isPathInMusicFolder(files[0]!.path), true);
    expect(storage.isPathInMusicFolder(files[1]!.path), true);
    expect(await files[0]!.readAsBytes(), dataOne);
    expect(await files[1]!.readAsBytes(), dataTwo);
  });

  test('does not fetch public http cover art', () async {
    final storage = await FileStorage.create();
    var requests = 0;
    final file = await HttpOverrides.runZoned(
      () => storage.saveMusic(
        <int>[0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4],
        {
          'videoId': 'plain-cover',
          'title': 'Plain Cover',
          'thumbnails': [
            {'url': 'http://example.com/cover.jpg'},
          ],
        },
      ),
      createHttpClient: (context) {
        requests++;
        throw StateError('network request');
      },
    );

    expect(file, isNotNull);
    expect(await file!.exists(), true);
    expect(requests, 0);
  });

  test('saveDownloadedFile moves a complete part file into the library',
      () async {
    final storage = await FileStorage.create();
    final data = [0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4];
    final part = File('${storage.musicPath}/.partials/move.part');
    await part.parent.create(recursive: true);
    await part.writeAsBytes(data, flush: true);

    final file = await storage.saveDownloadedFile(
      part,
      {'videoId': 'move', 'title': 'Move Me'},
      expectedBytes: data.length,
    );

    expect(file, isNotNull);
    expect(await part.exists(), false);
    expect(await file!.exists(), true);
    expect(storage.isPathInMusicFolder(file.path), true);
    expect((await file.readAsBytes()).length, greaterThanOrEqualTo(data.length));
  });

  test('saveDownloadedFile rejects an incomplete part file', () async {
    final storage = await FileStorage.create();
    final part = File('${storage.musicPath}/.partials/short.part');
    await part.parent.create(recursive: true);
    await part.writeAsBytes([0x1A, 0x45, 0xDF, 0xA3], flush: true);

    final file = await storage.saveDownloadedFile(
      part,
      {'videoId': 'short', 'title': 'Short'},
      expectedBytes: 8,
    );

    expect(file, isNull);
    expect(await part.exists(), true);
  });

  test('an empty title gets a usable file name', () async {
    final storage = await FileStorage.create();
    final file = await storage.saveMusic(
      [0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4],
      {'videoId': 'empty-title', 'title': '???', 'thumbnails': const []},
    );

    expect(file, isNotNull);
    expect(file!.uri.pathSegments.last, 'audio.m4a');
    expect(await file.exists(), true);
  });

  test('long Unicode titles keep the file name within 255 UTF-8 bytes',
      () async {
    final storage = await FileStorage.create();
    final title = List.filled(300, 'é').join();
    final file = await storage.saveMusic(
      [0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4],
      {'videoId': 'long-title', 'title': title, 'thumbnails': const []},
    );

    expect(file, isNotNull);
    final name = file!.uri.pathSegments.last;
    expect(utf8.encode(name).length,
        lessThanOrEqualTo(FileStorage.maxFileNameBytes));
    expect(name.endsWith('.m4a'), isTrue);
    expect(await file.exists(), isTrue);
  });

  test('two backups made in the same second keep both files', () async {
    final storage = await FileStorage.create();
    final first = await storage.saveBackUp({'value': 1});
    final second = await storage.saveBackUp({'value': 2});

    expect(first, isNotEmpty);
    expect(second, isNotEmpty);
    expect(first, isNot(second));
    expect(await File(first).exists(), isTrue);
    expect(await File(second).exists(), isTrue);
    expect(jsonDecode(await File(first).readAsString()), {'value': 1});
    expect(jsonDecode(await File(second).readAsString()), {'value': 2});
  });

  test('keeps a custom folder setting when the folder cannot be opened',
      () async {
    final settings = GetIt.I<SettingsManager>();
    final blocker = File('${tempDir.path}/not-a-folder');
    await blocker.writeAsString('x');
    final custom = '${blocker.path}/custom';
    settings.appFolder = custom;
    final fallback = Directory('${tempDir.path}/fallback');

    final storage = await FileStorage.create(defaultDirectory: fallback);

    expect(settings.appFolder, custom);
    expect(storage.musicPath, '${fallback.path}/Music');
    expect(await Directory(storage.musicPath).exists(), isTrue);
  });

  test('path containment rejects symbolic links that leave the root', () async {
    final storage = await FileStorage.create();
    final root = storage.musicPath;
    final outsideDir = Directory('${tempDir.path}/outside');
    await outsideDir.create();
    final outside = File('${outsideDir.path}/secret.txt');
    await outside.writeAsString('secret');
    final link = Link('$root/escape');
    try {
      await link.create(outsideDir.path);
    } on FileSystemException {
      return;
    }

    expect(storage.isPathInMusicFolder('$root/escape/secret.txt'), false);
    expect(storage.isPathInMusicFolder(link.path), false);
  });
}
