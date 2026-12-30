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
}
