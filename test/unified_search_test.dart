import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/unified_search_service.dart';

void main() {
  group('filterSongsByQuery', () {
    final songs = [
      {
        'videoId': '1',
        'title': 'Midnight Road',
        'artist': 'The Tests',
        'albumName': 'Night Album',
      },
      {
        'videoId': '2',
        'title': 'Morning Light',
        'artists': [
          {'name': 'Midnight Band'},
        ],
        'subtitle': 'Midnight Band • Day Album',
      },
      {
        'videoId': '3',
        'title': 'Road Song',
        'artist': 'Other Artist',
        'albumName': 'Road Album',
      },
    ];

    test('matches title, artist, album and subtitle without case', () {
      expect(filterSongsByQuery(songs, 'midnight').length, 2);
      expect(
        filterSongsByQuery(songs, 'QUEEN').map((s) => s['videoId']),
        isEmpty,
      );
      expect(
        filterSongsByQuery(songs, 'night').map((s) => s['videoId']),
        containsAll(['1', '2']),
      );
      expect(filterSongsByQuery(songs, 'day').single['videoId'], '2');
    });

    test('requires every word of the query', () {
      expect(filterSongsByQuery(songs, 'road midnight').single['videoId'], '1');
      expect(filterSongsByQuery(songs, 'road missing'), isEmpty);
    });

    test('puts title matches first and respects the limit', () {
      final all = filterSongsByQuery(songs, 'road');
      expect(all.map((s) => s['videoId']), ['3', '1']);

      final limited = filterSongsByQuery(songs, 'road', limit: 1);
      expect(limited.map((s) => s['videoId']), ['3']);
    });

    test('returns nothing for a blank query or zero limit', () {
      expect(filterSongsByQuery(songs, '   '), isEmpty);
      expect(filterSongsByQuery(songs, 'road', limit: 0), isEmpty);
      expect(filterSongsByQuery(const [], 'road'), isEmpty);
    });
  });

  group('songsFromYouTubeSearch', () {
    test('collects songs from sections and skips other items', () {
      final feed = {
        'sections': [
          {
            'contents': [
              {'videoId': 'yt-1', 'title': 'First'},
              {'title': 'No video id'},
            ],
          },
          {
            'contents': [
              {'videoId': 'yt-2', 'title': 'Second'},
              {'videoId': 'yt-3', 'title': 'Third'},
            ],
          },
        ],
      };
      expect(songsFromYouTubeSearch(feed).map((s) => s['videoId']), [
        'yt-1',
        'yt-2',
        'yt-3',
      ]);
      expect(songsFromYouTubeSearch(feed, limit: 2).map((s) => s['videoId']), [
        'yt-1',
        'yt-2',
      ]);
      expect(songsFromYouTubeSearch(const {}), isEmpty);
    });
  });

  group('UnifiedSearchService', () {
    Map<String, dynamic> song(String id) => {'videoId': id, 'title': id};

    test('searches all enabled sources together and trims the query', () async {
      final calls = <String>[];
      Future<List<Map<String, dynamic>>> source(
        String name,
        String query,
      ) async {
        calls.add(name);
        return [song('$name-result')];
      }

      final service = UnifiedSearchService(
        localSearch: (q) => source('local', q),
        downloadsSearch: (q) => source('downloads', q),
        streamingSearch: (q) => source('streaming', q),
        remoteSearch: (q) => source('remote', q),
      );

      final results = await service.search('  blue  ');

      expect(calls.toSet(), {'local', 'downloads', 'streaming', 'remote'});
      expect(calls.every((name) => name.isNotEmpty), true);
      for (final source in SearchSource.values) {
        expect(results.itemsFor(source).single['videoId'], isNotEmpty);
        expect(results.errorFor(source), isNull);
      }
    });

    test('skips disabled sources', () async {
      final calls = <SearchSource>[];
      Future<List<Map<String, dynamic>>> track(SearchSource source) async {
        calls.add(source);
        return [song(source.name)];
      }

      final service = UnifiedSearchService(
        localSearch: (q) => track(SearchSource.local),
        downloadsSearch: (q) => track(SearchSource.downloads),
        streamingSearch: (q) => track(SearchSource.streaming),
        remoteSearch: (q) => track(SearchSource.remote),
      );

      final results = await service.search(
        'blue',
        enabled: {SearchSource.local, SearchSource.remote},
      );

      expect(calls, [SearchSource.local, SearchSource.remote]);
      expect(results.itemsFor(SearchSource.local), hasLength(1));
      expect(results.itemsFor(SearchSource.remote), hasLength(1));
      expect(results.itemsFor(SearchSource.downloads), isEmpty);
      expect(results.itemsFor(SearchSource.streaming), isEmpty);
    });

    test('a failed source does not stop the other sources', () async {
      final service = UnifiedSearchService(
        localSearch: (q) async => [song('local-1')],
        downloadsSearch: (q) async => throw Exception('offline'),
        streamingSearch: (q) async => [song('stream-1')],
        remoteSearch: (q) async => throw Exception('server down'),
      );

      final results = await service.search('blue');

      expect(results.itemsFor(SearchSource.local), hasLength(1));
      expect(results.itemsFor(SearchSource.streaming), hasLength(1));
      expect(results.itemsFor(SearchSource.downloads), isEmpty);
      expect(
        results.errorFor(SearchSource.downloads),
        'Could not search downloads.',
      );
      expect(
        results.errorFor(SearchSource.remote),
        'Could not search remote servers.',
      );
      expect(results.errorFor(SearchSource.local), isNull);
      expect(results.errorFor(SearchSource.streaming), isNull);
    });

    test('runs sources at the same time', () async {
      final local = Completer<List<Map<String, dynamic>>>();
      final streaming = Completer<List<Map<String, dynamic>>>();
      var localStarted = false;
      var streamingStarted = false;

      final service = UnifiedSearchService(
        localSearch: (q) {
          localStarted = true;
          return local.future;
        },
        streamingSearch: (q) {
          streamingStarted = true;
          return streaming.future;
        },
      );

      final pending = service.search('blue');
      await Future<void>.delayed(Duration.zero);
      expect(localStarted, true);
      expect(streamingStarted, true);

      local.complete([song('local-1')]);
      streaming.complete([song('stream-1')]);
      final results = await pending;
      expect(results.itemsFor(SearchSource.local), hasLength(1));
      expect(results.itemsFor(SearchSource.streaming), hasLength(1));
    });

    test('blank query and no enabled sources do not call any source', () async {
      var calls = 0;
      Future<List<Map<String, dynamic>>> callback(String q) async {
        calls++;
        return [song('x')];
      }

      final service = UnifiedSearchService(
        localSearch: callback,
        downloadsSearch: callback,
        streamingSearch: callback,
        remoteSearch: callback,
      );

      expect((await service.search('   ')).results, isEmpty);
      expect((await service.search('blue', enabled: {})).results, isEmpty);
      expect(calls, 0);
    });

    test('a missing callback gives an empty list for that source', () async {
      final service = UnifiedSearchService(
        localSearch: (q) async => [song('local-1')],
      );
      final results = await service.search('blue');
      expect(results.itemsFor(SearchSource.local), hasLength(1));
      expect(results.itemsFor(SearchSource.streaming), isEmpty);
      expect(results.errorFor(SearchSource.streaming), isNull);
    });
  });
}
