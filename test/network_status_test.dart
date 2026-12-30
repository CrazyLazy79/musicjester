import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/network_status.dart';

void main() {
  tearDown(() {
    NetworkStatus.debugCheck = null;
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
}
