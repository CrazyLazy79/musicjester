import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/secret_box.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/settings_validation.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  final secretBox = SecretBox(List<int>.filled(32, 7));

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-settings-validation');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('malformed stored settings do not crash startup', () async {
    final box = await Hive.openBox('SETTINGS');
    await box.putAll({
      'THEME_MODE': 999,
      'LANGUAGE': 'unknown',
      'ACCENT_COLOR': 'red',
      'STREAMING_QUALITY': 8,
      'DOWNLOAD_QUALITY': 'fast',
      'CROSSFADE_SECONDS': 'long',
      'PLAY_DOWNLOADS_FIRST': 'yes',
      'LOCATION': 42,
      'AUTO_DETECT_COUNTRY': false,
      'EQUALIZER_PARAMETERS': {'bands': 'broken'},
      'LOUDNESS_TARGET_GAIN': 'loud',
      'LYRICS_OFFSETS': 'broken',
      'RECENT_FOLDERS': 'broken',
    });

    final settings = await SettingsManager.create(secretBox: secretBox);

    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.language['value'], 'en-IN');
    expect(settings.accentColor, isNull);
    expect(settings.streamingQuality, AudioQuality.high);
    expect(settings.downloadQuality, AudioQuality.high);
    expect(settings.crossfadeSeconds, 0);
    expect(settings.playDownloadsFirst, true);
    expect(settings.location['value'], 'IN');
    expect(settings.equalizerBandsGain, isEmpty);
    expect(settings.loudnessTargetGain, 0.0);
    expect(settings.lyricsOffsets, isEmpty);
    expect(settings.recentFolders, isEmpty);

    await settings.setEqualizerBandsGain(0, 0.5);
    expect(settings.equalizerBandsGain, isEmpty);
  });

  test('non-finite stored settings do not crash startup', () async {
    final box = await Hive.openBox('SETTINGS');
    await box.putAll({
      'CROSSFADE_SECONDS': double.infinity,
      'LOUDNESS_TARGET_GAIN': double.nan,
      'LYRICS_OFFSETS': {
        'nan': double.nan,
        'inf': double.infinity,
        'good': 1500,
      },
    });

    final settings = await SettingsManager.create(secretBox: secretBox);

    expect(settings.crossfadeSeconds, 0);
    expect(settings.loudnessTargetGain, 0.0);
    expect(settings.lyricsOffsets, {'good': 1500});
  });

  test('invalid incoming settings are rejected before writing', () async {
    final settings = await SettingsManager.create(secretBox: secretBox);
    settings.playDownloadsFirst = false;
    settings.setSearchSources({'local'});

    for (final bad in <Map<String, dynamic>>[
      {'NOT_A_SETTING': true},
      {'THEME_MODE': 999},
      {'STREAMING_QUALITY': 5},
      {'PLAY_DOWNLOADS_FIRST': 'yes'},
      {'ACCENT_COLOR': 'red'},
      {
        'EQUALIZER_PARAMETERS': {
          'bands': [
            {'gain': 'loud'},
          ],
        },
      },
      {
        'EQUALIZER_PARAMETERS': {
          'bands': [
            {'index': 0, 'gain': 20.0},
          ],
        },
      },
      {'LOUDNESS_TARGET_GAIN': 5.0},
      {'CROSSFADE_SECONDS': 2.5},
      {'CROSSFADE_SECONDS': -2},
      {
        'SEARCH_SOURCES': [1],
      },
      {
        'LYRICS_OFFSETS': {'song-a': 'bad'},
      },
      {
        'LYRICS_OFFSETS': {'song-a': double.nan},
      },
    ]) {
      await expectLater(settings.setSettings(bad), throwsArgumentError);
    }

    expect(settings.playDownloadsFirst, false);
    expect(settings.savedSearchSources, {'local'});
  });

  test('restore resets public settings missing from the backup', () async {
    final settings = await SettingsManager.create(secretBox: secretBox);
    settings.playDownloadsFirst = false;
    settings.amoledBlack = false;
    settings.setSearchSources({'local'});
    settings.setLastFmApiKeys(
      apiKey: 'private-key',
      apiSecret: 'private-secret',
    );
    await settings.addRecentFolder('/private/folder');
    final box = Hive.box('SETTINGS');
    await box.put('UNKNOWN_RUNTIME_KEY', 'keep');

    await settings.replacePublicSettings({'PLAY_DOWNLOADS_FIRST': true});

    expect(settings.playDownloadsFirst, true);
    expect(settings.amoledBlack, true);
    expect(settings.savedSearchSources, isNull);
    expect(settings.lastFmApiKey, 'private-key');
    expect(settings.lastFmApiSecret, 'private-secret');
    expect(settings.recentFolders, ['/private/folder']);
    expect(box.get('UNKNOWN_RUNTIME_KEY'), 'keep');
  });

  test('updating settings keeps unrelated public settings', () async {
    final settings = await SettingsManager.create(secretBox: secretBox);
    settings.amoledBlack = false;
    settings.setSearchSources({'local'});

    await settings.setSettings({'PLAY_DOWNLOADS_FIRST': true});

    expect(settings.playDownloadsFirst, true);
    expect(settings.amoledBlack, false);
    expect(settings.savedSearchSources, {'local'});
  });

  test('backup keeps only valid public settings', () async {
    final box = await Hive.openBox('SETTINGS');
    await box.putAll({
      'THEME_MODE': 1,
      'UNKNOWN_SETTING': true,
      'LASTFM_API_KEY': 'private-key',
      'STREAMING_QUALITY': 8,
      'CROSSFADE_SECONDS': 'long',
      'LYRICS_OFFSETS': {'bad': double.nan},
    });
    final settings = await SettingsManager.create(secretBox: secretBox);

    final backup = settings.settingsForBackup;

    expect(backup['THEME_MODE'], 1);
    expect(backup.containsKey('UNKNOWN_SETTING'), isFalse);
    expect(backup.containsKey('LASTFM_API_KEY'), isFalse);
    expect(backup.containsKey('STREAMING_QUALITY'), isFalse);
    expect(backup.containsKey('CROSSFADE_SECONDS'), isFalse);
    expect(backup.containsKey('LYRICS_OFFSETS'), isFalse);
    expect(SettingsValidation.isValidSettings(backup), isTrue);
    expect(settings.secretBox, same(secretBox));
  });

  test('reads an encrypted secret with a temporary matching key', () async {
    final box = await Hive.openBox('SETTINGS');
    final keyBytes = List<int>.filled(32, 9);
    await box.put(
      'LASTFM_API_SECRET_ENC',
      SecretBox(keyBytes).encrypt('saved-secret'),
    );
    final settings = await SettingsManager.create(
      secretBox: SecretBox(keyBytes, persistent: false),
    );

    expect(settings.lastFmApiSecret, 'saved-secret');
  });

  test(
    'settings reuses one fallback key file when no keyring is used',
    () async {
      final first = await SettingsManager.create();
      final second = await SettingsManager.create();

      expect(second.secretBox, isNot(same(first.secretBox)));
      expect(second.secretBox.canPersist, isTrue);
      expect(
        second.secretBox.decrypt(first.secretBox.encrypt('shared')),
        'shared',
      );
    },
  );

  test('valid equalizer settings load and update bands', () async {
    final settings = await SettingsManager.create(secretBox: secretBox);
    await settings.setEqualizerParameters({
      'bands': [
        {'gain': 0.25},
        {'gain': -0.5},
      ],
    });
    expect(settings.equalizerBandsGain, [0.25, -0.5]);

    await settings.setEqualizerBandsGain(1, 0.75);
    expect(settings.equalizerBandsGain, [0.25, 0.75]);
    await settings.setEqualizerBandsGain(99, 1.0);
    expect(settings.equalizerBandsGain, [0.25, 0.75]);
    await settings.setEqualizerBandsGain(0, 100.0);
    expect(settings.equalizerBandsGain, [15.0, 0.75]);

    await Hive.close();
    Hive.init(tempDir.path);
    final restarted = await SettingsManager.create(secretBox: secretBox);
    expect(restarted.equalizerBandsGain, [15.0, 0.75]);
  });

  test('invalid equalizer bands and loudness gain are rejected', () async {
    final settings = await SettingsManager.create(secretBox: secretBox);
    await settings.setEqualizerParameters({
      'bands': [
        {'index': 0, 'gain': 0.5},
      ],
    });
    expect(settings.equalizerBandsGain, [0.5]);

    await settings.setEqualizerParameters({
      'bands': [
        {'index': 0, 'gain': 20.0},
      ],
    });
    expect(settings.equalizerBandsGain, isEmpty);

    await settings.setEqualizerParameters({
      'bands': [
        for (var i = 0; i < 33; i++) {'index': i, 'gain': 0.0},
      ],
    });
    expect(settings.equalizerBandsGain, isEmpty);

    settings.loudnessTargetGain = 5.0;
    expect(settings.loudnessTargetGain, 1.0);
    settings.loudnessTargetGain = -5.0;
    expect(settings.loudnessTargetGain, -1.0);
  });

  test('Last.fm secrets are encrypted in Hive and migrated', () async {
    final box = await Hive.openBox('SETTINGS');
    await box.putAll({
      'LASTFM_API_SECRET': 'legacy-secret',
      'LASTFM_SESSION_KEY': 'legacy-session',
    });

    final settings = await SettingsManager.create(secretBox: secretBox);
    expect(settings.lastFmApiSecret, 'legacy-secret');
    expect(settings.lastFmSessionKey, 'legacy-session');
    expect(box.get('LASTFM_API_SECRET'), isNull);
    expect(box.get('LASTFM_SESSION_KEY'), isNull);
    final secretSaved = box.get('LASTFM_API_SECRET_ENC') as String;
    final sessionSaved = box.get('LASTFM_SESSION_KEY_ENC') as String;
    expect(secretSaved.startsWith(SecretBox.versionPrefix), isTrue);
    expect(sessionSaved.startsWith(SecretBox.versionPrefix), isTrue);
    expect(secretSaved.contains('legacy-secret'), isFalse);
    expect(sessionSaved.contains('legacy-session'), isFalse);

    settings.setLastFmApiKeys(apiKey: 'new-key', apiSecret: 'new-secret');
    settings.setLastFmSession(sessionKey: 'new-session', username: 'user');
    expect(settings.lastFmApiSecret, 'new-secret');
    expect(settings.lastFmSessionKey, 'new-session');
    expect(box.get('LASTFM_API_SECRET'), isNull);
    expect(box.get('LASTFM_SESSION_KEY'), isNull);
    expect(box.get('LASTFM_API_SECRET_ENC'), isNot('new-secret'));
    expect(box.get('LASTFM_SESSION_KEY_ENC'), isNot('new-session'));

    final backup = settings.settingsForBackup;
    for (final key in const [
      'LASTFM_API_SECRET',
      'LASTFM_SESSION_KEY',
      'LASTFM_API_SECRET_ENC',
      'LASTFM_SESSION_KEY_ENC',
    ]) {
      expect(backup.containsKey(key), isFalse);
    }

    await Hive.close();
    Hive.init(tempDir.path);
    final restarted = await SettingsManager.create(secretBox: secretBox);
    expect(restarted.lastFmApiSecret, 'new-secret');
    expect(restarted.lastFmSessionKey, 'new-session');
    expect(restarted.lastFmUsername, 'user');
  });

  test('a temporary device key does not lose Last.fm secrets', () async {
    final box = await Hive.openBox('SETTINGS');
    await box.putAll({
      'LASTFM_API_SECRET': 'legacy-secret',
      'LASTFM_SESSION_KEY': 'legacy-session',
    });
    final outageKey = SecretBox.generate(persistent: false);
    final settings = await SettingsManager.create(secretBox: outageKey);

    expect(settings.lastFmApiSecret, 'legacy-secret');
    expect(settings.lastFmSessionKey, 'legacy-session');
    expect(box.get('LASTFM_API_SECRET'), 'legacy-secret');
    expect(box.get('LASTFM_SESSION_KEY'), 'legacy-session');
    expect(box.get('LASTFM_API_SECRET_ENC'), isNull);
    expect(box.get('LASTFM_SESSION_KEY_ENC'), isNull);

    settings.setLastFmSession(sessionKey: 'outage-session', username: 'user');
    expect(settings.lastFmSessionKey, 'outage-session');
    expect(box.get('LASTFM_SESSION_KEY'), 'outage-session');
    expect(box.get('LASTFM_SESSION_KEY_ENC'), isNull);

    await Hive.close();
    Hive.init(tempDir.path);
    final recovered = await SettingsManager.create(secretBox: secretBox);
    expect(recovered.lastFmApiSecret, 'legacy-secret');
    expect(recovered.lastFmSessionKey, 'outage-session');
    final reopened = Hive.box('SETTINGS');
    expect(reopened.get('LASTFM_API_SECRET'), isNull);
    expect(reopened.get('LASTFM_SESSION_KEY'), isNull);
    expect(reopened.get('LASTFM_SESSION_KEY_ENC'), isNotNull);
    expect(recovered.lastFmUsername, 'user');
  });
}
