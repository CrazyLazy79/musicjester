import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/network_status.dart';

void main() {
  tearDown(() {
    NetworkStatus.debugCheck = null;
    NetworkStatus.debugChanges = null;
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
}
