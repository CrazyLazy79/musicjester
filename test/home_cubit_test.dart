import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/home/cubit/home_cubit.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic({this.browseResult, this.failMore = false})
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
  final bool failMore;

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
  Future<Map<String, dynamic>> browseContinuation({
    String additionalParams = '',
    Map<String, dynamic>? body,
    int limit = 2,
  }) async {
    if (failMore) throw Exception('more failed');
    return {'sections': [], 'continuation': null};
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
  test('shows a friendly error with no stack trace when Home fails', () async {
    final cubit = HomeCubit(_FakeYTMusic());
    await cubit.fetch();
    final state = cubit.state as HomeError;
    expect(
      state.message,
      'Could not load this page. Check your connection and try again.',
    );
    expect(state.message, isNot(contains('Exception')));
  });

  test('shows a friendly error when an offline feed has no sections', () async {
    final cubit = HomeCubit(
      _FakeYTMusic(browseResult: {'chips': [], 'sections': []}),
    );
    await cubit.fetch();
    final state = cubit.state as HomeError;
    expect(
      state.message,
      'Could not load this page. Check your connection and try again.',
    );
  });

  test('keeps loaded sections when loading more fails', () async {
    final cubit = HomeCubit(
      _FakeYTMusic(
        browseResult: {
          'chips': [],
          'sections': [
            {'title': 'First', 'contents': []},
          ],
          'continuation': 'next',
        },
        failMore: true,
      ),
    );
    await cubit.fetch();
    await cubit.fetchNext();
    final state = cubit.state as HomeSuccess;
    expect(state.sections.length, 1);
    expect(state.loadingMore, false);
  });

  test(
    'keeps the newest Home response when an older load finishes last',
    () async {
      final music = _ControlledYTMusic();
      final cubit = HomeCubit(music);
      final first = cubit.fetch();
      await Future<void>.delayed(Duration.zero);
      expect(music.browseCalls.length, 1);
      final second = cubit.fetch();
      await Future<void>.delayed(Duration.zero);
      expect(music.browseCalls.length, 2);

      music.browseCalls[1].complete({
        'chips': [],
        'sections': [
          {'title': 'New', 'contents': []},
        ],
      });
      await second;
      expect((cubit.state as HomeSuccess).sections.first['title'], 'New');

      music.browseCalls[0].complete({
        'chips': [],
        'sections': [
          {'title': 'Old', 'contents': []},
        ],
      });
      await first;
      expect((cubit.state as HomeSuccess).sections.first['title'], 'New');
    },
  );

  test(
    'keeps a new Home load when an older continuation finishes late',
    () async {
      final music = _ControlledYTMusic();
      final cubit = HomeCubit(music);
      final first = cubit.fetch();
      await Future<void>.delayed(Duration.zero);
      expect(music.browseCalls.length, 1);
      music.browseCalls[0].complete({
        'chips': [],
        'sections': [
          {'title': 'First', 'contents': []},
        ],
        'continuation': 'next',
      });
      await first;

      final more = cubit.fetchNext();
      expect(music.continuationCalls.length, 1);
      final reload = cubit.fetch();
      await Future<void>.delayed(Duration.zero);
      expect(music.browseCalls.length, 2);
      music.browseCalls[1].complete({
        'chips': [],
        'sections': [
          {'title': 'New', 'contents': []},
        ],
      });
      await reload;
      music.continuationCalls[0].complete({
        'chips': [],
        'sections': [
          {'title': 'Old more', 'contents': []},
        ],
        'continuation': null,
      });
      await more;
      final state = cubit.state as HomeSuccess;
      expect(state.sections.map((section) => section['title']), ['New']);
    },
  );
}
