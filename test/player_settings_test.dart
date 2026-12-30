import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-player-settings');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('play from downloads first is on by default and persists', () async {
    final settings = await SettingsManager.create();
    expect(settings.playDownloadsFirst, true);

    settings.playDownloadsFirst = false;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    Hive.init(tempDir.path);
    final restarted = await SettingsManager.create();
    expect(restarted.playDownloadsFirst, false);
  });

  test('backup keeps the play from downloads first setting', () async {
    final settings = await SettingsManager.create();
    settings.playDownloadsFirst = false;
    final backup = settings.settingsForBackup;
    expect(backup['PLAY_DOWNLOADS_FIRST'], false);

    final restored = await SettingsManager.create();
    await restored.setSettings({'PLAY_DOWNLOADS_FIRST': true});
    expect(restored.playDownloadsFirst, true);
    expect(
      SettingsManager.privateBackupKeys.contains('PLAY_DOWNLOADS_FIRST'),
      false,
    );
  });
}
