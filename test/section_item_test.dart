import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/section_item.dart';
import 'package:gyawun/core/widgets/sections/section_multi_column.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:m3e_collection/m3e_collection.dart';
import 'package:yt_music/ytmusic.dart';

class _FakeYTMusic implements YTMusic {
  Object? error;
  Completer<Map<String, dynamic>>? pending;

  @override
  Future<Map<String, dynamic>> getMoreItems({String continuation = ''}) {
    if (pending != null) return pending!.future;
    if (error != null) return Future.error(error!);
    return Future.value({'items': [], 'continuation': null});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeYTMusic ytMusic;

  setUp(() async {
    await GetIt.I.reset();
    ytMusic = _FakeYTMusic();
    GetIt.I.registerSingleton<YTMusic>(ytMusic);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget app(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: S.delegate.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );
  }

  Map<String, dynamic> section() => {
    'title': 'Songs',
    'viewType': 'SINGLE_COLUMN',
    'continuation': 'next-page',
    'contents': [
      {'videoId': 'song-1', 'title': 'First song'},
    ],
  };

  testWidgets('Load More failure clears loading and shows an error', (
    tester,
  ) async {
    ytMusic.error = Exception('offline');
    await tester.pumpWidget(app(SectionItem(section: section())));
    await tester.pump();

    expect(find.text('Load More'), findsOneWidget);
    await tester.tap(find.text('Load More'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Load More'), findsOneWidget);
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(tester.takeException(), isNull);

    // Let the toast timer finish so the test leaves no pending timers.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('keeps the card width after the window width changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      app(
        const SectionMultiColumn(
          items: [
            {'title': 'First'},
            {'title': 'Second'},
            {'title': 'Third'},
          ],
        ),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<PageView>(find.byType(PageView))
          .controller!
          .viewportFraction,
      closeTo(450 / 1200, 0.001),
    );

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<PageView>(find.byType(PageView))
          .controller!
          .viewportFraction,
      closeTo(350 / 400, 0.001),
    );
  });

  testWidgets('completing Load More after dispose does not throw', (
    tester,
  ) async {
    final completer = Completer<Map<String, dynamic>>();
    ytMusic.pending = completer;
    await tester.pumpWidget(app(SectionItem(section: section())));
    await tester.pump();

    await tester.tap(find.text('Load More'));
    await tester.pump();
    await tester.pumpWidget(app(const SizedBox()));
    completer.complete({'items': [], 'continuation': null});
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
