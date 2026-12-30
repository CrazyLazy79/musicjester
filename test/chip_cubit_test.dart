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
    final cubit = ChipCubit(yt, endpoint: genreEndpoint, searchQuery: 'Rock music');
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
    final cubit = ChipCubit(yt, endpoint: genreEndpoint, searchQuery: 'Rock music');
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
    final cubit = ChipCubit(yt, endpoint: genreEndpoint, searchQuery: 'Rock music');
    await cubit.fetch();
    expect(cubit.state, isA<ChipSuccess>());
    expect(yt.searched, ['Rock music']);
  });

  test('shows a friendly error when both genre page and search fail', () async {
    final yt = _FakeYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint, searchQuery: 'Rock music');
    await cubit.fetch();
    final state = cubit.state as ChipError;
    expect(yt.searched, ['Rock music']);
    expect(state.message, 'Could not load this genre. Check your connection and try again.');
    expect(state.message, isNot(contains('Exception')));
  });

  test('shows a friendly error when a plain chip page fails', () async {
    final yt = _FakeYTMusic();
    final cubit = ChipCubit(yt, endpoint: genreEndpoint);
    await cubit.fetch();
    final state = cubit.state as ChipError;
    expect(state.message, contains('Could not load this page'));
    expect(yt.searched, isEmpty);
  });
}
