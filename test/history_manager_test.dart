import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/secret_box.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late HistoryManager history;

  setUp(() async {
    await GetIt.I.reset();
    tempDir = await Directory.systemTemp.createTemp('mj-history-test');
    Hive.init(tempDir.path);
    settings = await SettingsManager.create(
      secretBox: SecretBox(List<int>.filled(32, 3)),
    );
    GetIt.I.registerSingleton<SettingsManager>(settings);
    history = await HistoryManager.create();
  });

  tearDown(() async {
    await GetIt.I.reset();
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'recent searches are returned by save time, newest when reversed',
    () async {
      await history.searches.add('zebra');
      await history.searches.add('apple');
      await history.searches.add('mango');
      await history.searches.add('banana');

      final oldestFirst = history.searches
          .getList()
          .map((entry) => entry['query'])
          .toList();
      expect(oldestFirst, ['zebra', 'apple', 'mango', 'banana']);
      expect(oldestFirst.reversed.take(3), ['banana', 'mango', 'apple']);
      expect(
        history.searches
            .getList(filter: 'AN')
            .map((entry) => entry['query'])
            .toList(),
        ['mango', 'banana'],
      );
    },
  );

  test('old plain search history still loads and sorts first', () async {
    await Hive.box('SEARCH_HISTORY').put('legacy', 'Legacy Query');
    await history.searches.add('New Query');

    expect(history.searches.getList().map((entry) => entry['query']).toList(), [
      'Legacy Query',
      'New Query',
    ]);
  });

  test(
    'old song history entries are normalized and can be played again',
    () async {
      await history.songs.setHistory({
        'old-id': {'videoId': 'old-id', 'title': 'Old song'},
        'broken-id': {
          'videoId': 'broken-id',
          'title': 'Broken song',
          'plays': 'two',
          'updatedAt': 'later',
        },
      });

      final loaded = history.songs.getList();
      final old = loaded.firstWhere((entry) => entry['videoId'] == 'old-id');
      expect(old['plays'], 0);
      expect(old['updatedAt'], 0);
      expect(old['createdAt'], 0);

      await history.songs.add({'videoId': 'old-id', 'title': 'Old song'});
      final saved = history.songs.all['old-id'] as Map;
      expect(saved['plays'], 1);
      expect(saved['updatedAt'], isA<int>());
      expect(saved['updatedAt'], greaterThan(0));

      await history.songs.add({'videoId': 'broken-id', 'title': 'Broken song'});
      final broken = history.songs.all['broken-id'] as Map;
      expect(broken['plays'], 1);
      expect(broken['updatedAt'], isA<int>());

      final sorted = history.songs.getList();
      expect(sorted.first['videoId'], 'broken-id');
      expect(sorted.last['videoId'], 'old-id');
    },
  );

  test(
    'non-finite search history times do not crash loading or saving',
    () async {
      await Hive.box(
        'SEARCH_HISTORY',
      ).put('infinite', {'query': 'Infinite', 'updatedAt': double.infinity});
      await Hive.box(
        'SEARCH_HISTORY',
      ).put('nan', {'query': 'Not a number', 'updatedAt': double.nan});

      final loaded = history.searches.getList();
      expect(
        loaded.map((entry) => entry['query']),
        containsAll(['Infinite', 'Not a number']),
      );
      await history.searches.add('New search');
      expect(history.searches.getList().last['query'], 'New search');
    },
  );

  test('song history fills and checks the videoId from its box key', () async {
    final box = Hive.box('SONG_HISTORY');
    await box.put('keyed-id', {'title': 'Keyed song'});

    final loaded = history.songs.getList();
    expect(loaded.single['videoId'], 'keyed-id');
    await history.songs.remove(loaded.single);
    expect(history.songs.all, isEmpty);

    await history.songs.setHistory({
      'keyed-id': {'title': 'Keyed song'},
    });
    expect((history.songs.all['keyed-id'] as Map)['videoId'], 'keyed-id');

    await expectLater(
      history.songs.setHistory({
        'keyed-id': {'videoId': 'other-id', 'title': 'Mismatch'},
      }),
      throwsArgumentError,
    );
    await expectLater(
      history.songs.setHistory({
        'keyed-id': {'videoId': '', 'title': 'Empty id'},
      }),
      throwsArgumentError,
    );
  });

  test(
    'corrupt song history values are replaced and normalized safely',
    () async {
      await Hive.box('SONG_HISTORY').put('weird', 'not a map');
      await Hive.box('SONG_HISTORY').put('non-finite', {
        'videoId': 'non-finite',
        'title': 'Bad values',
        'plays': double.infinity,
        'createdAt': double.negativeInfinity,
        'updatedAt': double.nan,
      });

      final loaded = history.songs.getList();
      final bad = loaded.firstWhere(
        (entry) => entry['videoId'] == 'non-finite',
      );
      expect(bad['plays'], 0);
      expect(bad['createdAt'], 0);
      expect(bad['updatedAt'], 0);

      await history.songs.add({'videoId': 'weird', 'title': 'Weird'});
      expect((history.songs.all['weird'] as Map)['plays'], 1);
      await history.songs.add({'videoId': 'non-finite', 'title': 'Bad values'});
      expect((history.songs.all['non-finite'] as Map)['plays'], 1);
    },
  );
}
