import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/search/cubit/search_cubit.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic({this.failSuggestions = false})
    : super(
        config: YTConfig(
          visitorData: 'v',
          language: 'en',
          location: 'US',
          apiKey: 'k',
          clientName: 'WEB_REMIX',
          clientVersion: '1',
        ),
      );

  final bool failSuggestions;

  @override
  Future<List<Map<String, dynamic>>> getSearchSuggestions(
    String query, {
    bool detailedRuns = false,
  }) async {
    if (failSuggestions) throw Exception('suggestions failed');
    return [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-search-sources');
    Hive.init(tempDir.path);
    await GetIt.I.reset();
    GetIt.I.registerSingleton<HistoryManager>(await HistoryManager.create());
  });

  tearDown(() async {
    await Hive.close();
    await GetIt.I.reset();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('saves chip choices and loads them after a restart', () async {
    final settings = await SettingsManager.create();
    expect(settings.savedSearchSources, isNull);

    settings.setSearchSources({'local', 'downloads'});
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await Hive.close();
    Hive.init(tempDir.path);
    final restarted = await SettingsManager.create();
    expect(restarted.savedSearchSources, {'local', 'downloads'});

    restarted.setSearchSources({});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    Hive.init(tempDir.path);
    final allOff = await SettingsManager.create();
    expect(allOff.savedSearchSources, isEmpty);
  });

  test('search suggestions fall back to recent searches on errors',
      () async {
    final settings = await SettingsManager.create();
    GetIt.I.registerSingleton<SettingsManager>(settings);
    await GetIt.I<HistoryManager>().searches.add('first query');
    final cubit = SearchCubit(
      _FakeYTMusic(failSuggestions: true),
      settings: settings,
    );

    final suggestions = await cubit.getSuggestions('que');

    expect(suggestions.map((entry) => entry['query']), ['first query']);
    await cubit.close();
  });

  test(
    'search cubit starts with saved sources and saves each toggle',
    () async {
      final settings = await SettingsManager.create();
      settings.setSearchSources({'local', 'remote'});
      final calls = <String>[];
      Future<List<Map<String, dynamic>>> run(String name, String q) async {
        calls.add(name);
        return [];
      }

      final service = UnifiedSearchService(
        localSearch: (q) => run('local', q),
        downloadsSearch: (q) => run('downloads', q),
        streamingSearch: (q) => run('streaming', q),
        remoteSearch: (q) => run('remote', q),
      );

      final cubit = SearchCubit(
        _FakeYTMusic(),
        unifiedSearch: service,
        settings: settings,
      );
      expect(cubit.enabledSources, {SearchSource.local, SearchSource.remote});

      await cubit.search('blue');
      expect(calls, ['local', 'remote']);

      calls.clear();
      await cubit.setSourceEnabled(SearchSource.downloads, true);
      expect(cubit.enabledSources, contains(SearchSource.downloads));
      expect(settings.savedSearchSources, contains('downloads'));
      expect(calls, ['local', 'downloads', 'remote']);

      calls.clear();
      await cubit.setSourceEnabled(SearchSource.local, false);
      expect(cubit.enabledSources, isNot(contains(SearchSource.local)));
      expect(settings.savedSearchSources, isNot(contains('local')));
      expect(calls, ['downloads', 'remote']);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await Hive.close();
      Hive.init(tempDir.path);
      final restartedSettings = await SettingsManager.create();
      expect(restartedSettings.savedSearchSources, {'downloads', 'remote'});
    },
  );

  test(
    'suggestions use newest searches first when fallback is needed',
    () async {
      final settings = await SettingsManager.create();
      GetIt.I.registerSingleton<SettingsManager>(settings);
      final history = GetIt.I<HistoryManager>();
      await history.searches.add('zebra');
      await history.searches.add('apple');
      await history.searches.add('mango');
      await history.searches.add('banana');
      final cubit = SearchCubit(_FakeYTMusic(), settings: settings);
      addTearDown(cubit.close);

      final suggestions = await cubit.getSuggestions('query');
      expect(suggestions.map((entry) => entry['query']).toList(), [
        'banana',
        'mango',
        'apple',
        'zebra',
      ]);
    },
  );
}
