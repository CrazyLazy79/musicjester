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

    test('converts video results and marks them as videos', () {
      final feed = {
        'sections': [
          {
            'contents': [
              {'videoId': 'yt-video', 'title': 'Live Video'},
            ],
          },
        ],
      };
      final videos = videosFromYouTubeSearch(feed);
      expect(videos.single['type'], 'VIDEO');
      expect(videos.single['videoId'], 'yt-video');
      expect(songsFromYouTubeSearch(feed).single['type'], 'SONG');
    });
  });

  group('artistsFromYouTubeSearch and albumsFromYouTubeSearch', () {
    final feed = {
      'sections': [
        {
          'contents': [
            {'videoId': 'yt-1', 'title': 'Song'},
            {
              'title': 'Blue Artist',
              'subtitle': 'Artist',
              'type': 'ARTIST',
              'endpoint': {'browseId': 'UC1'},
            },
            {
              'title': 'Blue Channel',
              'type': 'PROFILE',
              'endpoint': {'browseId': 'UC2'},
            },
            {
              'title': 'Blue Album',
              'subtitle': 'Blue Artist • 2020',
              'type': 'ALBUM',
              'endpoint': {'browseId': 'MPRE1'},
            },
            {'title': 'No endpoint', 'type': 'ARTIST'},
            {'title': 'Empty endpoint', 'type': 'ALBUM', 'endpoint': {}},
            {
              'title': 'Playlist',
              'type': 'PLAYLIST',
              'endpoint': {'browseId': 'PL1'},
            },
          ],
        },
      ],
    };

    test('collects artists with browse endpoints', () {
      final artists = artistsFromYouTubeSearch(feed);
      expect(artists.map((item) => item['title']), [
        'Blue Artist',
        'Blue Channel',
      ]);
      expect(artists.first['type'], 'ARTIST');
      expect(artists.last['type'], 'PROFILE');
      expect(artists.first['endpoint'], {'browseId': 'UC1'});
      expect(
        artistsFromYouTubeSearch(feed, limit: 1).map((item) => item['title']),
        ['Blue Artist'],
      );
      expect(artistsFromYouTubeSearch(const {}), isEmpty);
    });

    test('collects albums with browse endpoints', () {
      final albums = albumsFromYouTubeSearch(feed);
      expect(albums.map((item) => item['title']), ['Blue Album']);
      expect(albums.single['type'], 'ALBUM');
      expect(albums.single['endpoint'], {'browseId': 'MPRE1'});
      expect(albumsFromYouTubeSearch(const {}), isEmpty);
    });

    test('fills the type when an item has none', () {
      final albums = albumsFromYouTubeSearch({
        'sections': [
          {
            'contents': [
              {
                'title': 'Untyped Album',
                'endpoint': {'browseId': 'MPRE2'},
              },
            ],
          },
        ],
      });
      expect(albums.single['type'], 'ALBUM');
    });
  });

  test('filters artists and albums separately from songs', () {
    final results = UnifiedSearchResults(
      results: {
        SearchSource.streaming: [
          {'videoId': 'yt-song', 'title': 'Stream Song', 'type': 'SONG'},
          {
            'title': 'Stream Artist',
            'type': 'ARTIST',
            'endpoint': {'browseId': 'UC1'},
          },
          {
            'title': 'Stream Album',
            'type': 'ALBUM',
            'endpoint': {'browseId': 'MPRE1'},
          },
          {
            'title': 'Stream Single',
            'subtitle': 'Single • Artist • 2026',
            'type': 'ALBUM',
            'endpoint': {'browseId': 'MPRE2'},
          },
          {'videoId': 'yt-video', 'title': 'Stream Video', 'type': 'VIDEO'},
        ],
      },
      errors: const {},
    );
    List<Object?> titles(
      SearchTypeFilter type, {
      SearchDurationFilter duration = SearchDurationFilter.any,
      Set<String> downloadedIds = const {},
    }) => filterUnifiedSearchResults(
      results,
      typeFilter: type,
      durationFilter: duration,
      downloadedIds: downloadedIds,
    ).itemsFor(SearchSource.streaming).map((item) => item['title']).toList();

    expect(titles(SearchTypeFilter.artists), ['Stream Artist']);
    expect(titles(SearchTypeFilter.albums), ['Stream Album']);
    expect(
      titles(SearchTypeFilter.artists, duration: SearchDurationFilter.under3),
      ['Stream Artist'],
    );
    expect(
      titles(SearchTypeFilter.albums, duration: SearchDurationFilter.under3),
      ['Stream Album'],
    );
    expect(titles(SearchTypeFilter.songs), ['Stream Song']);
    expect(titles(SearchTypeFilter.all), [
      'Stream Song',
      'Stream Artist',
      'Stream Album',
      'Stream Single',
      'Stream Video',
    ]);
    expect(titles(SearchTypeFilter.downloaded, downloadedIds: {'yt-song'}), [
      'Stream Song',
    ]);
    expect(isPlayableSearchResult({'videoId': 'yt-song'}), isTrue);
    expect(
      isPlayableSearchResult({
        'endpoint': {'browseId': 'UC1'},
      }),
      isFalse,
    );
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

    test('publishes a result set when each source finishes', () async {
      final local = Completer<List<Map<String, dynamic>>>();
      final streaming = Completer<List<Map<String, dynamic>>>();
      final updates = <UnifiedSearchResults>[];
      final service = UnifiedSearchService(
        localSearch: (q) => local.future,
        streamingSearch: (q) => streaming.future,
        offlineCheck: () async => false,
      );

      final pending = service.search('blue', onUpdate: updates.add);
      await Future<void>.delayed(Duration.zero);
      local.complete([song('local-1')]);
      await Future<void>.delayed(Duration.zero);

      expect(updates, hasLength(1));
      expect(updates.single.itemsFor(SearchSource.local), hasLength(1));
      expect(updates.single.isPending(SearchSource.streaming), isTrue);
      expect(updates.single.itemsFor(SearchSource.streaming), isEmpty);

      streaming.complete([song('stream-1')]);
      final results = await pending;
      expect(updates.last.isPending(SearchSource.streaming), isFalse);
      expect(results.itemsFor(SearchSource.streaming), hasLength(1));
    });

    test('times out a slow source and keeps other results', () async {
      final slow = Completer<List<Map<String, dynamic>>>();
      final service = UnifiedSearchService(
        localSearch: (q) => slow.future,
        streamingSearch: (q) async => [song('stream-1')],
        offlineCheck: () async => false,
        sourceTimeout: const Duration(milliseconds: 20),
      );

      final results = await service.search('blue');

      expect(results.itemsFor(SearchSource.streaming), hasLength(1));
      expect(results.itemsFor(SearchSource.local), isEmpty);
      expect(results.errorFor(SearchSource.local), isNotNull);
      slow.complete([song('late-local')]);
      await Future<void>.delayed(Duration.zero);
    });

    test('cancels updates after the token is cancelled', () async {
      final slow = Completer<List<Map<String, dynamic>>>();
      final updates = <UnifiedSearchResults>[];
      final token = SearchCancelToken();
      final service = UnifiedSearchService(
        localSearch: (q) => slow.future,
        offlineCheck: () async => false,
      );

      final pending = service.search(
        'blue',
        cancelToken: token,
        onUpdate: updates.add,
      );
      await Future<void>.delayed(Duration.zero);
      token.cancel();
      final results = await pending;

      expect(updates, isEmpty);
      expect(results.itemsFor(SearchSource.local), isEmpty);
      slow.complete([song('late-local')]);
      await Future<void>.delayed(Duration.zero);
      expect(updates, isEmpty);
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

    test('keeps a local untagged track with the same title as a download', () {
      final local = [
        {
          'videoId': 'local:1',
          'title': 'Hello',
          'filePath': '/music/hello_local.mp3',
        },
      ];
      final downloads = [
        {
          'videoId': 'yt-1',
          'title': 'Hello',
          'artist': 'Adele',
          'path': '/music/hello_download.m4a',
        },
      ];
      final result = deduplicateLocalSongs(local, downloads);
      expect(result.map((s) => s['videoId']), ['local:1']);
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

    test('filters results by source, type and duration', () {
      final results = UnifiedSearchResults(
        results: {
          SearchSource.local: [
            {
              'videoId': 'local:1',
              'title': 'Short Song',
              'duration_seconds': 120,
            },
            {'videoId': 'local:2', 'title': 'Long Song', 'duration': '12:15'},
          ],
          SearchSource.streaming: [
            {
              'videoId': 'yt-1',
              'title': 'Video Clip',
              'type': 'VIDEO',
              'lengthSeconds': 240,
            },
            {
              'videoId': 'yt-2',
              'title': 'Saved Song',
              'type': 'SONG',
              'durationMs': 420000,
            },
          ],
        },
        errors: {SearchSource.remote: 'Could not search remote servers.'},
        skipped: {SearchSource.remote},
      );

      expect(
        filterUnifiedSearchResults(
          results,
          sourceFilter: SearchSourceFilter.local,
        ).itemsFor(SearchSource.local).map((s) => s['videoId']),
        ['local:1', 'local:2'],
      );
      expect(
        filterUnifiedSearchResults(
          results,
          sourceFilter: SearchSourceFilter.local,
        ).itemsFor(SearchSource.streaming),
        isEmpty,
      );

      final videos = filterUnifiedSearchResults(
        results,
        typeFilter: SearchTypeFilter.videos,
      );
      expect(videos.itemsFor(SearchSource.streaming).single['videoId'], 'yt-1');
      expect(videos.itemsFor(SearchSource.local), isEmpty);

      final songs = filterUnifiedSearchResults(
        results,
        typeFilter: SearchTypeFilter.songs,
      );
      expect(songs.itemsFor(SearchSource.streaming).single['videoId'], 'yt-2');
      expect(songs.itemsFor(SearchSource.local), hasLength(2));

      final downloaded = filterUnifiedSearchResults(
        results,
        typeFilter: SearchTypeFilter.downloaded,
        downloadedIds: {'yt-2'},
      );
      expect(
        downloaded.itemsFor(SearchSource.streaming).single['videoId'],
        'yt-2',
      );
      expect(downloaded.itemsFor(SearchSource.local), isEmpty);
      expect(downloaded.skipped, {SearchSource.remote});
      expect(downloaded.errorFor(SearchSource.remote), isNotNull);
    });

    test('filters by duration and handles missing durations', () {
      final results = UnifiedSearchResults(
        results: {
          SearchSource.local: [
            {'videoId': 'short', 'title': 'Short', 'duration_seconds': 179},
            {'videoId': 'mid', 'title': 'Mid', 'durationSeconds': 180},
            {'videoId': 'edge', 'title': 'Edge', 'length': 600},
            {'videoId': 'long', 'title': 'Long', 'duration': 601},
            {'videoId': 'unknown', 'title': 'Unknown'},
          ],
        },
        errors: const {},
      );
      List<Object?> ids(SearchDurationFilter filter) =>
          filterUnifiedSearchResults(
            results,
            durationFilter: filter,
          ).itemsFor(SearchSource.local).map((s) => s['videoId']).toList();

      expect(ids(SearchDurationFilter.any), [
        'short',
        'mid',
        'edge',
        'long',
        'unknown',
      ]);
      expect(ids(SearchDurationFilter.under3), ['short']);
      expect(ids(SearchDurationFilter.from3to10), ['mid', 'edge']);
      expect(ids(SearchDurationFilter.over10), ['long']);
      expect(searchDurationSeconds({'duration_seconds': '3:45'}), 225);
      expect(searchDurationSeconds({'duration': 90}), 90);
      expect(searchDurationSeconds({'duration': 'bad'}), isNull);
      expect(searchDurationSeconds({'subtitle': 'Artist • Album • 4:05'}), 245);
      expect(
        searchDurationSeconds({'subtitle': 'Artist • 1M views • 12:00'}),
        720,
      );
      expect(searchDurationSeconds({'subtitle': 'Artist • 2020'}), isNull);
      expect(searchDurationSeconds(const {}), isNull);
    });

    test(
      'filters real local, remote and video results and keeps unknown lengths',
      () {
        final results = UnifiedSearchResults(
          results: {
            SearchSource.local: [
              {
                'videoId': 'local:1',
                'local': true,
                'title': 'Local Short',
                'duration_seconds': 150,
              },
              {'videoId': 'local:2', 'local': true, 'title': 'Local Unknown'},
            ],
            SearchSource.remote: [
              {
                'videoId': 'remote:subsonic:1',
                'remote': true,
                'title': 'Remote Long',
                'duration_seconds': '8:20',
              },
              {
                'videoId': 'remote:subsonic:2',
                'remote': true,
                'title': 'Remote Unknown',
              },
            ],
            SearchSource.streaming: [
              {
                'videoId': 'yt-song',
                'title': 'Stream Song',
                'type': 'SONG',
                'subtitle': 'Artist • 2:30',
              },
              {
                'videoId': 'yt-video',
                'title': 'Stream Video',
                'type': 'VIDEO',
                'subtitle': 'Channel • 1M views • 4:00',
              },
              {
                'videoId': 'yt-video-unknown',
                'title': 'Unknown Video',
                'type': 'VIDEO',
                'subtitle': 'Channel • 12K views',
              },
            ],
          },
          errors: const {},
        );

        List<Object?> ids(
          SearchSource source, {
          SearchSourceFilter sourceFilter = SearchSourceFilter.all,
          SearchTypeFilter type = SearchTypeFilter.all,
          SearchDurationFilter duration = SearchDurationFilter.any,
        }) => filterUnifiedSearchResults(
          results,
          sourceFilter: sourceFilter,
          typeFilter: type,
          durationFilter: duration,
        ).itemsFor(source).map((s) => s['videoId']).toList();

        expect(ids(SearchSource.local), ['local:1', 'local:2']);
        expect(ids(SearchSource.remote), [
          'remote:subsonic:1',
          'remote:subsonic:2',
        ]);
        expect(ids(SearchSource.streaming, type: SearchTypeFilter.songs), [
          'yt-song',
        ]);
        expect(ids(SearchSource.streaming, type: SearchTypeFilter.videos), [
          'yt-video',
          'yt-video-unknown',
        ]);
        // Unknown lengths stay when no length filter is selected.
        expect(
          ids(SearchSource.streaming, type: SearchTypeFilter.videos),
          contains('yt-video-unknown'),
        );
        expect(ids(SearchSource.local, duration: SearchDurationFilter.under3), [
          'local:1',
        ]);
        expect(
          ids(SearchSource.remote, duration: SearchDurationFilter.from3to10),
          ['remote:subsonic:1'],
        );
        expect(
          ids(SearchSource.streaming, duration: SearchDurationFilter.under3),
          ['yt-song'],
        );
        expect(
          ids(SearchSource.streaming, duration: SearchDurationFilter.from3to10),
          ['yt-video'],
        );
        expect(searchDurationSeconds({'lengthText': '4:05'}), 245);
        expect(
          searchDurationSeconds({
            'lengthText': {'simpleText': '4:05'},
          }),
          245,
        );
        expect(searchDurationSeconds({'duration': 'PT1H2M3S'}), 3723);
      },
    );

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
