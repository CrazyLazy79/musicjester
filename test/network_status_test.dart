import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/network_status.dart';

void main() {
  setUp(() {
    NetworkStatus.debugReset();
  });

  tearDown(() {
    NetworkStatus.debugCheck = null;
    NetworkStatus.debugChanges = null;
    NetworkStatus.debugReset();
  });

  test('detects offline connectivity results', () {
    expect(isOfflineResults([]), isTrue);
    expect(isOfflineResults([ConnectivityResult.none]), isTrue);
    expect(isOfflineResults([ConnectivityResult.wifi]), isFalse);
    expect(
      isOfflineResults([ConnectivityResult.wifi, ConnectivityResult.none]),
      isFalse,
    );
    expect(
      isOfflineResults([ConnectivityResult.mobile, ConnectivityResult.wifi]),
      isFalse,
    );
  });

  test('isOffline uses the connectivity check', () async {
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    expect(await NetworkStatus.isOffline(), isTrue);

    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    expect(await NetworkStatus.isOffline(), isFalse);
  });

  test('offline messages tell the user what still works', () {
    expect(offlineSongMessage, contains('downloaded song'));
    expect(offlineQueueMessage, contains('downloaded songs'));
  });

  test('onReconnect gives an event only for online results', () async {
    final changes = StreamController<List<ConnectivityResult>>();
    NetworkStatus.debugChanges = changes.stream;
    final events = <void>[];
    final sub = NetworkStatus.onReconnect.listen(events.add);

    changes.add([ConnectivityResult.none]);
    changes.add([ConnectivityResult.wifi]);
    changes.add([ConnectivityResult.none]);
    changes.add([ConnectivityResult.mobile]);
    await Future<void>.delayed(Duration.zero);

    expect(events.length, 2);
    await sub.cancel();
    await changes.close();
  });

  test('app resume sends a reconnect event only when online', () async {
    NetworkStatus.debugChanges = const Stream.empty();
    final events = <void>[];
    final sub = NetworkStatus.onReconnect.listen(events.add);

    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    await NetworkStatus.refreshAfterAppResume();
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    await NetworkStatus.refreshAfterAppResume();
    await Future<void>.delayed(Duration.zero);

    expect(events.length, 1);
    await sub.cancel();
  });

  test('an online check after offline sends a reconnect event', () async {
    NetworkStatus.debugChanges = const Stream.empty();
    final events = <void>[];
    final sub = NetworkStatus.onReconnect.listen(events.add);

    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    expect(await NetworkStatus.isOffline(), true);
    await Future<void>.delayed(Duration.zero);
    expect(events, isEmpty);

    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    expect(await NetworkStatus.isOffline(), false);
    await Future<void>.delayed(Duration.zero);
    expect(events.length, 1);

    expect(await NetworkStatus.isOffline(), false);
    await Future<void>.delayed(Duration.zero);
    expect(events.length, 1);

    await sub.cancel();
  });

  test('notifyReconnected sends a reconnect event', () async {
    NetworkStatus.debugChanges = const Stream.empty();
    final events = <void>[];
    final sub = NetworkStatus.onReconnect.listen(events.add);

    NetworkStatus.notifyReconnected();
    await Future<void>.delayed(Duration.zero);
    expect(events.length, 1);

    await sub.cancel();
  });

  test(
    'app resume does not send a reconnect event when already online',
    () async {
      NetworkStatus.debugChanges = const Stream.empty();
      NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
      await NetworkStatus.isOffline();
      final events = <void>[];
      final sub = NetworkStatus.onReconnect.listen(events.add);

      await NetworkStatus.refreshAfterAppResume();
      await Future<void>.delayed(Duration.zero);

      expect(events, isEmpty);
      await sub.cancel();
    },
  );
}
