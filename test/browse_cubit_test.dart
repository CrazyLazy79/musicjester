import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/browse/cubit/browse_cubit.dart';
import 'package:yt_music/yt_music.dart';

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
  test('ignores an older browse response that finishes late', () async {
    final music = _ControlledYTMusic();
    final cubit = BrowseCubit(music, endpoint: {'browseId': 'FEmusic_home'});
    addTearDown(cubit.close);

    final first = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    final second = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    expect(music.browseCalls.length, 2);

    music.browseCalls[1].complete({
      'header': {'title': 'New page'},
      'sections': [
        {'title': 'New section', 'contents': []},
      ],
      'continuation': null,
    });
    await second;

    music.browseCalls[0].complete({
      'header': {'title': 'Old page'},
      'sections': [
        {'title': 'Old section', 'contents': []},
      ],
      'continuation': null,
    });
    await first;

    final state = cubit.state as BrowseSuccess;
    expect(state.header['title'], 'New page');
    expect(state.sections.single['title'], 'New section');
  });

  test('load more failure keeps the loaded sections', () async {
    final music = _ControlledYTMusic();
    final cubit = BrowseCubit(music, endpoint: {'browseId': 'PL1'});
    addTearDown(cubit.close);

    final first = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    music.browseCalls[0].complete({
      'header': {'title': 'Playlist'},
      'sections': [
        {'title': 'First section', 'contents': []},
      ],
      'continuation': 'next-page',
    });
    await first;

    final more = cubit.fetchNext();
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as BrowseSuccess).loadingMore, isTrue);
    music.continuationCalls[0].completeError(Exception('network failed'));
    await more;

    final state = cubit.state as BrowseSuccess;
    expect(state.sections.single['title'], 'First section');
    expect(state.continuation, 'next-page');
    expect(state.loadingMore, isFalse);
  });

  test('ignores a continuation from a replaced load', () async {
    final music = _ControlledYTMusic();
    final cubit = BrowseCubit(music, endpoint: {'browseId': 'PL1'});
    addTearDown(cubit.close);

    final first = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    music.browseCalls[0].complete({
      'header': {'title': 'Old'},
      'sections': [
        {'title': 'Old section', 'contents': []},
      ],
      'continuation': 'next-page',
    });
    await first;

    final more = cubit.fetchNext();
    await Future<void>.delayed(Duration.zero);
    final reload = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    music.browseCalls[1].complete({
      'header': {'title': 'New'},
      'sections': [
        {'title': 'New section', 'contents': []},
      ],
      'continuation': null,
    });
    await reload;

    music.continuationCalls[0].complete({
      'sections': [
        {'title': 'Old more', 'contents': []},
      ],
      'continuation': null,
    });
    await more;

    final state = cubit.state as BrowseSuccess;
    expect(state.sections.single['title'], 'New section');
  });

  test('does not emit after the cubit is closed during a fetch', () async {
    final music = _ControlledYTMusic();
    final cubit = BrowseCubit(music, endpoint: {'browseId': 'FEmusic_home'});

    final fetch = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    music.browseCalls[0].complete({
      'header': {'title': 'Late'},
      'sections': [
        {'title': 'Late section', 'contents': []},
      ],
      'continuation': null,
    });
    await fetch;
  });
}
