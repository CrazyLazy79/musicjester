import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/chip/cubit/chip_cubit.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic({this.browseResult, this.searchResult})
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

  final Map<String, dynamic>? browseResult;
  final Map<String, dynamic>? searchResult;
  final List<String> searched = [];

  @override
  Future<Map<String, dynamic>> browse({
    Map<String, dynamic>? body,
    int limit = 2,
    String additionalParams = '',
  }) async {
    if (browseResult == null) throw Exception('browse failed');
    return browseResult!;
  }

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
    searched.add(query);
    if (searchResult == null) throw Exception('search failed');
    return searchResult!;
  }
}

class _ControlledYTMusic extends YTMusic {
  _ControlledYTMusic()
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

  final browseCalls = <Completer<Map<String, dynamic>>>[];
  final continuationCalls = <Completer<Map<String, dynamic>>>[];

  @override
  Future<Map<String, dynamic>> browse({
    Map<String, dynamic>? body,
    int limit = 2,
    String additionalParams = '',
  }) {
    final completer = Completer<Map<String, dynamic>>();
    browseCalls.add(completer);
    return completer.future;
  }

  @override
  Future<Map<String, dynamic>> browseContinuation({
    String additionalParams = '',
    Map<String, dynamic>? body,
    int limit = 2,
  }) {
    final completer = Completer<Map<String, dynamic>>();
    continuationCalls.add(completer);
    return completer.future;
  }
}

void main() {
  final genreEndpoint = {
    'browseId': 'FEmusic_moods_and_genres_category',
    'params': 'ggMPOg1uXzJKTm5jUEZ5Uzlu',
  };

  test('loads the genre page when it works', () async {
    final yt = _FakeYTMusic(
      browseResult: {
        'sections': [
          {
            'title': 'Featured playlists',
            'contents': [
              {'title': 'Rock Hits'},
            ],
          },
        ],
        'continuation': null,
      },
      searchResult: {
        'sections': [
          {
            'contents': [
              {'title': 'Search result'},
            ],
          },
        ],
      },
    );
    final cubit = ChipCubit(
      yt,
      endpoint: genreEndpoint,
      searchQuery: 'Rock music',
    );
    await cubit.fetch();
    final state = cubit.state as ChipSuccess;
    expect(state.sections.single['title'], 'Featured playlists');
    expect(yt.searched, isEmpty);
  });

  test('uses search when the genre page fails', () async {
    final yt = _FakeYTMusic(
      searchResult: {
        'sections': [
          {
            'contents': [
              {'title': 'Rock search result'},
            ],
          },
        ],
      },
    );
    final cubit = ChipCubit(
      yt,
      endpoint: genreEndpoint,
      searchQuery: 'Rock music',
    );
    await cubit.fetch();
    final state = cubit.state as ChipSuccess;
    expect(yt.searched, ['Rock music']);
    expect(state.sections.single['viewType'], 'SINGLE_COLUMN');
    expect(state.continuation, isNull);
  });

  test('uses search when the genre page has no real content', () async {
    final yt = _FakeYTMusic(
      browseResult: {
        'sections': [
          {'contents': []},
        ],
      },
      searchResult: {
        'sections': [
          {
            'contents': [
              {'title': 'Rock search result'},
            ],
          },
        ],
      },
    );
    final cubit = ChipCubit(
      yt,
      endpoint: genreEndpoint,
      searchQuery: 'Rock music',
    );
    await cubit.fetch();
    expect(cubit.state, isA<ChipSuccess>());
    expect(yt.searched, ['Rock music']);
  });

  test('shows a friendly error when both genre page and search fail', () async {
    final yt = _FakeYTMusic();
    final cubit = ChipCubit(
      yt,
      endpoint: genreEndpoint,
      searchQuery: 'Rock music',
    );
    await cubit.fetch();
    final state = cubit.state as ChipError;
    expect(yt.searched, ['Rock music']);
    expect(state.type, ChipErrorType.genre);
  });

  test('shows a friendly error when a plain chip page fails', () async {
    final yt = _FakeYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);
    await cubit.fetch();
    final state = cubit.state as ChipError;
    expect(state.type, ChipErrorType.page);
    expect(yt.searched, isEmpty);
  });

  test('reports an empty plain chip page', () async {
    final yt = _FakeYTMusic(browseResult: {'sections': []});
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);
    await cubit.fetch();
    final state = cubit.state as ChipError;
    expect(state.type, ChipErrorType.nothingToShow);
  });

  test('ignores an older chip response that finishes late', () async {
    final yt = _ControlledYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);
    addTearDown(cubit.close);

    final first = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    final second = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    expect(yt.browseCalls.length, 2);

    yt.browseCalls[1].complete({
      'sections': [
        {
          'title': 'New',
          'contents': [
            {'title': 'New song'},
          ],
        },
      ],
    });
    await second;

    yt.browseCalls[0].complete({
      'sections': [
        {
          'title': 'Old',
          'contents': [
            {'title': 'Old song'},
          ],
        },
      ],
    });
    await first;

    final state = cubit.state as ChipSuccess;
    expect(state.sections.single['title'], 'New');
  });

  test('keeps loaded chip sections when load more fails', () async {
    final yt = _ControlledYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);
    addTearDown(cubit.close);

    final first = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    yt.browseCalls[0].complete({
      'sections': [
        {
          'title': 'First',
          'contents': [
            {'title': 'Song'},
          ],
        },
      ],
      'continuation': 'next-page',
    });
    await first;

    final more = cubit.fetchNext();
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as ChipSuccess).loadingMore, isTrue);
    yt.continuationCalls[0].completeError(Exception('network failed'));
    await more;

    final state = cubit.state as ChipSuccess;
    expect(state.sections.single['title'], 'First');
    expect(state.continuation, 'next-page');
    expect(state.loadingMore, isFalse);
  });

  test('does not emit after the cubit is closed during fetch', () async {
    final yt = _ControlledYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);

    final fetch = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    yt.browseCalls[0].complete({
      'sections': [
        {
          'title': 'Late',
          'contents': [
            {'title': 'Late song'},
          ],
        },
      ],
    });
    await fetch;
  });
}
