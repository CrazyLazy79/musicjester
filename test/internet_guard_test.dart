import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/core/widgets/internet_guard.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/network_status.dart';

class _FakeConnectivity implements Connectivity {
  final controller = StreamController<List<ConnectivityResult>>.broadcast(
    sync: true,
  );
  Completer<List<ConnectivityResult>>? checkPending;
  List<ConnectivityResult> result = [ConnectivityResult.wifi];

  @override
  Future<List<ConnectivityResult>> checkConnectivity() {
    if (checkPending != null) return checkPending!.future;
    return Future.value(result);
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;

  void dispose() {
    controller.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    NetworkStatus.debugReset();
    NetworkStatus.debugChanges = const Stream.empty();
  });

  tearDown(() {
    NetworkStatus.debugChanges = null;
    NetworkStatus.debugCheck = null;
    NetworkStatus.debugReset();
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
      home: child,
    );
  }

  testWidgets('calls the restored callback after the connection returns', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity()
      ..result = [ConnectivityResult.none];
    addTearDown(connectivity.dispose);
    var restored = 0;

    await tester.pumpWidget(
      app(
        InternetGuard(
          connectivity: connectivity,
          offlineRecheckInterval: null,
          onConnectivityRestored: () => restored++,
          child: const Text('App content'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.text('App content'), findsNothing);

    connectivity.result = [ConnectivityResult.wifi];
    connectivity.controller.add([ConnectivityResult.wifi]);
    await tester.pump();

    expect(find.text('App content'), findsOneWidget);
    expect(restored, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not attach a listener after early dispose', (tester) async {
    final connectivity = _FakeConnectivity();
    final pending = Completer<List<ConnectivityResult>>();
    connectivity.checkPending = pending;
    addTearDown(connectivity.dispose);

    await tester.pumpWidget(
      app(
        InternetGuard(
          connectivity: connectivity,
          child: const Text('App content'),
        ),
      ),
    );
    await tester.pump();

    await tester.pumpWidget(app(const SizedBox()));
    pending.complete([ConnectivityResult.wifi]);
    await tester.pump();

    expect(connectivity.controller.hasListener, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'checks connectivity again when the app returns to the foreground',
    (tester) async {
      final connectivity = _FakeConnectivity()
        ..result = [ConnectivityResult.none];
      addTearDown(connectivity.dispose);
      var restored = 0;

      await tester.pumpWidget(
        app(
          InternetGuard(
            connectivity: connectivity,
            offlineRecheckInterval: null,
            onConnectivityRestored: () => restored++,
            child: const Text('App content'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('App content'), findsNothing);

      // The network returns while Android blocks the app in the background.
      // No stream event arrives, so the resume check must recover the page.
      connectivity.result = [ConnectivityResult.wifi];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      expect(find.text('App content'), findsOneWidget);
      expect(restored, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('treats a network list with a transport as online', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity()
      ..result = [ConnectivityResult.wifi, ConnectivityResult.none];
    addTearDown(connectivity.dispose);

    await tester.pumpWidget(
      app(
        InternetGuard(
          connectivity: connectivity,
          offlineRecheckInterval: null,
          child: const Text('App content'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.text('App content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline polling recovers and notifies reconnect listeners', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity()
      ..result = [ConnectivityResult.none];
    addTearDown(connectivity.dispose);
    var restored = 0;
    final reconnects = <void>[];
    final reconnectSub = NetworkStatus.onReconnect.listen(reconnects.add);
    addTearDown(reconnectSub.cancel);

    await tester.pumpWidget(
      app(
        InternetGuard(
          connectivity: connectivity,
          offlineRecheckInterval: const Duration(milliseconds: 100),
          onConnectivityRestored: () => restored++,
          child: const Text('App content'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('App content'), findsNothing);

    // The network returns, but the change stream sends no event.
    connectivity.result = [ConnectivityResult.wifi];
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('App content'), findsOneWidget);
    expect(restored, 1);
    expect(reconnects, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
