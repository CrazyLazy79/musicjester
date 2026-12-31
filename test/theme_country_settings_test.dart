import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/home/cubit/home_cubit.dart';
import 'package:gyawun/services/country_data.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/ytmusic_config.dart';
import 'package:gyawun/themes/theme_presets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic() : super(config: _config);

  static final _config = YTConfig(
    visitorData: 'v',
    language: 'en',
    location: 'IN',
    apiKey: 'k',
    clientName: 'WEB_REMIX',
    clientVersion: '1',
  );

  int searchCalls = 0;
  String? lastQuery;

  @override
  Future<Map<String, dynamic>> browse({
    Map<String, dynamic>? body,
    int limit = 2,
    String additionalParams = '',
  }) async => {
    'chips': [],
    'sections': [
      {'title': 'Home mix', 'contents': []},
    ],
    'continuation': null,
  };

  @override
  Future<Map<String, dynamic>> search(
    String query, {
    String? filter,
    String? scope,
    int limit = 30,
    bool ignoreSpelling = false,
    String additionalParams = '',
    Map<String, dynamic>? endpoint,
  }) async {
    searchCalls++;
    lastQuery = query;
    expect(filter, 'songs');
    return {
      'sections': [
        {
          'contents': [
            {'videoId': 'in-1', 'title': 'Song one', 'subtitle': 'Artist'},
            {'videoId': 'in-2', 'title': 'Song two', 'subtitle': 'Artist'},
          ],
        },
      ],
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-country-theme');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('theme preset persists and clears a custom accent color', () async {
    final settings = await SettingsManager.create();
    expect(settings.themePreset, AppThemePreset.jester);

    settings.accentColor = const Color(0xFFFF0000);
    settings.themePreset = AppThemePreset.violet;
    expect(settings.accentColor, isNull);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    Hive.init(tempDir.path);
    await Hive.openBox('SETTINGS');
    final restarted = await SettingsManager.create();
    expect(restarted.themePreset, AppThemePreset.violet);
    expect(restarted.accentColor, isNull);
  });

  test('country detection reads the region from device locales', () {
    expect(detectCountryFromLocale('en_IN')?['value'], 'IN');
    expect(detectCountryFromLocale('sr_Latn_RS')?['value'], 'RS');
    expect(detectCountryFromLocale('en-US')?['value'], 'US');
    expect(detectCountryFromLocale('en'), isNull);
  });

  test('manual country turns off automatic detection', () async {
    final settings = await SettingsManager.create();
    expect(settings.autoDetectCountry, isTrue);

    settings.location = {'name': 'India', 'value': 'IN'};
    expect(settings.autoDetectCountry, isFalse);
    settings.countryMusicFirst = false;

    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    Hive.init(tempDir.path);
    await Hive.openBox('SETTINGS');
    final restarted = await SettingsManager.create();
    expect(restarted.location['value'], 'IN');
    expect(restarted.autoDetectCountry, isFalse);
    expect(restarted.countryMusicFirst, isFalse);
  });

  test('automatic country detection stays on after a restart', () async {
    final settings = await SettingsManager.create();
    expect(settings.autoDetectCountry, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    Hive.init(tempDir.path);
    await Hive.openBox('SETTINGS');
    final restarted = await SettingsManager.create();
    expect(restarted.autoDetectCountry, isTrue);
  });

  test(
    'an old backup country is not replaced by automatic detection',
    () async {
      final settings = await SettingsManager.create();
      expect(settings.autoDetectCountry, isTrue);
      await settings.setSettings({'LOCATION': 'IN'});
      expect(settings.location['value'], 'IN');
      expect(settings.autoDetectCountry, isFalse);
    },
  );

  test('Home puts a country section first when the setting is on', () async {
    final settings = await SettingsManager.create();
    settings.location = {'name': 'India', 'value': 'IN'};
    settings.countryMusicFirst = true;
    final ytmusic = _FakeYTMusic();
    final cubit = HomeCubit(ytmusic, settings: settings);
    addTearDown(cubit.close);

    await cubit.fetch();

    final state = cubit.state as HomeSuccess;
    expect(state.sections.first['countrySection'], 'India');
    expect(state.sections.first['contents'], hasLength(2));
    expect(state.sections.last['title'], 'Home mix');
    expect(ytmusic.searchCalls, 1);
    expect(ytmusic.lastQuery, 'Top songs in India');
  });

  test('AMOLED black keeps preset card colors', () {
    final preset = AppThemePreset.midnight;
    final scheme = preset.darkScheme(
      primary: preset.seedColor,
      pureBlack: true,
    );
    expect(scheme.surface, Colors.black);
    expect(scheme.surfaceContainerHigh, preset.darkSurfaceContainerHigh);
  });

  test('country, language and visitor updates reach YouTube requests', () {
    final ytmusic = _FakeYTMusic();
    updateYTMusicConfig(
      ytmusic,
      location: 'US',
      language: 'es',
      visitorData: 'visitor-1',
    );
    final client = ytmusic.context['context']['client'] as Map;
    expect(client['gl'], 'US');
    expect(client['hl'], 'es');
    expect(ytmusic.config.location, 'US');
    expect(ytmusic.config.language, 'es');
    expect(ytmusic.config.visitorData, 'visitor-1');
    expect(ytmusic.headers['X-Goog-Visitor-Id'], 'visitor-1');
  });

  test('Home reloads when the country setting changes', () async {
    final settings = await SettingsManager.create();
    settings.location = {'name': 'India', 'value': 'IN'};
    settings.countryMusicFirst = true;
    final ytmusic = _FakeYTMusic();
    final cubit = HomeCubit(ytmusic, settings: settings);
    addTearDown(cubit.close);
    await cubit.fetch();
    expect(ytmusic.searchCalls, 1);

    final reloaded = cubit.stream.firstWhere(
      (state) => state is HomeSuccess && state.sections.length == 1,
    );
    settings.countryMusicFirst = false;
    await reloaded;

    final state = cubit.state as HomeSuccess;
    expect(state.sections.first['title'], 'Home mix');
    expect(ytmusic.searchCalls, 1);
  });

  test('Home reloads when the language setting changes', () async {
    final settings = await SettingsManager.create();
    settings.location = {'name': 'India', 'value': 'IN'};
    settings.countryMusicFirst = true;
    final ytmusic = _FakeYTMusic();
    final cubit = HomeCubit(ytmusic, settings: settings);
    addTearDown(cubit.close);
    await cubit.fetch();
    expect(ytmusic.searchCalls, 1);

    final reloaded = cubit.stream.firstWhere(
      (state) => state is HomeSuccess && state.sections.length == 2,
    );
    settings.language = {'name': 'English (US)', 'value': 'en'};
    await reloaded;

    expect(ytmusic.searchCalls, 2);
  });

  test('Home skips the country section when the setting is off', () async {
    final settings = await SettingsManager.create();
    settings.location = {'name': 'India', 'value': 'IN'};
    settings.countryMusicFirst = false;
    final ytmusic = _FakeYTMusic();
    final cubit = HomeCubit(ytmusic, settings: settings);
    addTearDown(cubit.close);

    await cubit.fetch();

    final state = cubit.state as HomeSuccess;
    expect(state.sections, hasLength(1));
    expect(state.sections.first['title'], 'Home mix');
    expect(ytmusic.searchCalls, 0);
  });
}
