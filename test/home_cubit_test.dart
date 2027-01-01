import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/home/cubit/home_cubit.dart';
import 'package:gyawun/screens/home/home_page.dart';
import 'package:gyawun/services/settings_manager.dart';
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

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  Map<String, String> get location => const {
    'value': 'US',
    'name': 'United States',
  };

  @override
  Map<String, String> get language => const {'value': 'en', 'name': 'English'};

  @override
  bool get countryMusicFirst => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('reports an error state when Home fails', () async {
    final cubit = HomeCubit(_FakeYTMusic());
    await cubit.fetch();
    expect(cubit.state, isA<HomeError>());
  });

  test('shows a friendly error when an offline feed has no sections', () async {
    final cubit = HomeCubit(
      _FakeYTMusic(browseResult: {'chips': [], 'sections': []}),
    );
    await cubit.fetch();
    expect(cubit.state, isA<HomeError>());
  });

  testWidgets('shows the localized Home error on a Spanish screen', (
    tester,
  ) async {
    await GetIt.I.reset();
    addTearDown(GetIt.I.reset);
    GetIt.I.registerSingleton<YTMusic>(_FakeYTMusic());
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        supportedLocales: S.delegate.supportedLocales,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: const HomePage(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.text(
        'No se pudo cargar esta página. Comprueba tu conexión e inténtalo de nuevo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
