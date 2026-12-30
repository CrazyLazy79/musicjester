import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/unified_search_service.dart';

void main() {
  setUp(() {
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
  });

  tearDown(() {
    NetworkStatus.debugCheck = null;
  });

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
        offlineCheck: () async => false,
      );

      final results = await service.search('  blue  ');

      expect(calls.toSet(), {'local', 'downloads', 'streaming', 'remote'});
      expect(calls.every((name) => name.isNotEmpty), true);
      expect(results.skipped, isEmpty);
      for (final source in SearchSource.values) {
        expect(results.itemsFor(source).single['videoId'], isNotEmpty);
        expect(results.errorFor(source), isNull);
      }
    });

    test('skips streaming and remote quickly when offline', () async {
      final calls = <SearchSource>[];
      final service = UnifiedSearchService(
        localSearch: (q) async {
          calls.add(SearchSource.local);
          return [song('local-1')];
        },
        downloadsSearch: (q) async {
          calls.add(SearchSource.downloads);
          return [song('download-1')];
        },
        streamingSearch: (q) async {
          calls.add(SearchSource.streaming);
          throw StateError('streaming must not run offline');
        },
        remoteSearch: (q) async {
          calls.add(SearchSource.remote);
          throw StateError('remote must not run offline');
        },
        offlineCheck: () async => true,
      );

      final results = await service.search('blue');

      expect(calls.toSet(), {SearchSource.local, SearchSource.downloads});
      expect(results.itemsFor(SearchSource.local), hasLength(1));
      expect(results.itemsFor(SearchSource.downloads), hasLength(1));
      expect(results.itemsFor(SearchSource.streaming), isEmpty);
      expect(results.itemsFor(SearchSource.remote), isEmpty);
      expect(results.skipped, {SearchSource.streaming, SearchSource.remote});
      expect(results.isSkipped(SearchSource.local), false);
      expect(results.errors, isEmpty);
    });

    test('does not mark a disabled source as skipped offline', () async {
      final service = UnifiedSearchService(
        localSearch: (q) async => [song('local-1')],
        offlineCheck: () async => true,
      );
      final results = await service.search(
        'blue',
        enabled: {SearchSource.local, SearchSource.streaming},
      );
      expect(results.skipped, {SearchSource.streaming});
      expect(results.isSkipped(SearchSource.remote), false);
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

  group('download duplicate removal', () {
    test(
      'keeps the downloaded entry and drops the matching local file',
      () async {
        final service = UnifiedSearchService(
          localSearch: (q) async => [
            {
              'videoId': 'local:1',
              'title': 'Blue Song',
              'artist': 'The Tests',
              'albumName': 'Blue Album',
              'filePath': '/music/blue_song.m4a',
            },
            {
              'videoId': 'local:2',
              'title': 'Other Song',
              'artist': 'The Tests',
            },
          ],
          downloadsSearch: (q) async => [
            {
              'videoId': 'yt-1',
              'title': 'Blue Song',
              'artist': 'The Tests',
              'albumName': 'Blue Album',
            },
          ],
        );

        final results = await service.search('song');
        expect(results.itemsFor(SearchSource.local).map((s) => s['videoId']), [
          'local:2',
        ]);
        expect(
          results.itemsFor(SearchSource.downloads).map((s) => s['videoId']),
          ['yt-1'],
        );
      },
    );

    test('matches without case, extra spaces and artist lists', () {
      final local = [
        {
          'videoId': 'local:1',
          'title': '  blue   SONG ',
          'artists': [
            {'name': 'The Tests'},
          ],
        },
        {
          'videoId': 'local:2',
          'title': 'Blue Song',
          'artist': 'Another Artist',
        },
      ];
      final downloads = [
        {'videoId': 'yt-1', 'title': 'Blue Song', 'artist': 'the tests'},
      ];
      final result = deduplicateLocalSongs(local, downloads);
      expect(result.map((s) => s['videoId']), ['local:2']);
    });

    test('matches by file path when the tags differ', () {
      final local = [
        {
          'videoId': 'local:1',
          'title': 'Local Name',
          'filePath': '/Music/Blue Song.m4a',
        },
        {'videoId': 'local:2', 'title': 'Another', 'filePath': '/Music/a.mp3'},
      ];
      final downloads = [
        {
          'videoId': 'yt-1',
          'title': 'Blue Song',
          'path': '/music/blue song.m4a',
        },
      ];
      final result = deduplicateLocalSongs(local, downloads);
      expect(result.map((s) => s['videoId']), ['local:2']);
    });

    test('keeps the local entry when downloads are off or fail', () async {
      final localSongs = [
        {'videoId': 'local:1', 'title': 'Blue Song', 'artist': 'The Tests'},
      ];
      final downloads = [
        {'videoId': 'yt-1', 'title': 'Blue Song', 'artist': 'The Tests'},
      ];

      final offlineSearch = UnifiedSearchService(
        localSearch: (q) async => localSongs,
        downloadsSearch: (q) async => downloads,
      );
      final localOnly = await offlineSearch.search(
        'song',
        enabled: {SearchSource.local},
      );
      expect(localOnly.itemsFor(SearchSource.local), hasLength(1));

      final failedDownloads = UnifiedSearchService(
        localSearch: (q) async => localSongs,
        downloadsSearch: (q) async => throw Exception('disk error'),
      );
      final failed = await failedDownloads.search('song');
      expect(failed.itemsFor(SearchSource.local), hasLength(1));
      expect(failed.errorFor(SearchSource.downloads), isNotNull);
    });
  });
}
