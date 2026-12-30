import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/backup_codec.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-backup-restore');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'keeps search settings and lyrics offsets in backup and restore',
    () async {
      final settings = await SettingsManager.create();
      settings.setSearchSources({'local', 'downloads', 'streaming'});
      settings.setLyricsOffset('song-a', 1500);
      settings.setLyricsOffset('song-b', -500);

      final backup = settings.settingsForBackup;
      expect(backup['SEARCH_SOURCES'], ['local', 'downloads', 'streaming']);
      expect(backup['LYRICS_OFFSETS'], {'song-a': 1500, 'song-b': -500});

      final cleaned = BackupCodec.settingsForRestore(
        backup,
        SettingsManager.privateBackupKeys,
      );
      final restored = await SettingsManager.create();
      await restored.setSettings(cleaned);

      expect(restored.savedSearchSources, {'local', 'downloads', 'streaming'});
      expect(restored.lyricsOffsetFor('song-a'), 1500);
      expect(restored.lyricsOffsetFor('song-b'), -500);
    },
  );

  test('does not include private keys in a backup', () async {
    final settings = await SettingsManager.create();
    settings.setLastFmApiKeys(apiKey: 'key', apiSecret: 'secret');
    settings.setLastFmSession(sessionKey: 'session', username: 'user');
    settings.jamendoClientId = 'jamendo';
    settings.setSearchSources({'local'});

    final backup = settings.settingsForBackup;
    expect(backup.containsKey('LASTFM_API_KEY'), false);
    expect(backup.containsKey('LASTFM_API_SECRET'), false);
    expect(backup.containsKey('LASTFM_SESSION_KEY'), false);
    expect(backup.containsKey('LASTFM_USERNAME'), false);
    expect(backup.containsKey('JAMENDO_CLIENT_ID'), false);
    expect(backup.containsKey('APP_FOLDER'), false);
    expect(backup['SEARCH_SOURCES'], ['local']);
  });
}
