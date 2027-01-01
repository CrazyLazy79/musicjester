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
