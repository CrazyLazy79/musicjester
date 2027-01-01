import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Shown when a song needs the network while the device is offline.
const String offlineSongMessage =
    'You are offline. Connect to the internet to play this song, or play a downloaded song.';

/// Shown when a queue needs the network while the device is offline.
const String offlineQueueMessage =
    'You are offline. Connect to the internet to play this queue, or choose downloaded songs.';

/// Thrown when a song or queue needs the network while the device is offline.
class OfflinePlaybackException implements Exception {
  const OfflinePlaybackException();

  @override
  String toString() => 'OfflinePlaybackException';
}

/// Only tells if the device has a network connection. It does not send data.
class NetworkStatus {
  /// Test hook: replaces the platform connectivity check.
  static Future<List<ConnectivityResult>> Function()? debugCheck;

  /// Test hook: replaces the platform connectivity change stream.
  static Stream<List<ConnectivityResult>>? debugChanges;

  static final StreamController<void> _resumeReconnect =
      StreamController<void>.broadcast();
  static bool _lastCheckOffline = false;

  /// Gives an event when the device gets a network connection.
  ///
  /// Offline results are ignored. An unavailable platform stream gives no
  /// events and does not stop the app.
  static Stream<void> get onReconnect {
    final debug = debugChanges;
    Stream<List<ConnectivityResult>> changes;
    if (debug != null) {
      changes = debug;
    } else {
      try {
        changes = Connectivity().onConnectivityChanged;
      } catch (_) {
        changes = const Stream<List<ConnectivityResult>>.empty();
      }
    }
    final reconnects = changes
        .where((results) {
          _lastCheckOffline = isOfflineResults(results);
          return !_lastCheckOffline;
        })
        .map((_) {});
    return Stream<void>.multi((controller) {
      final subscriptions = <StreamSubscription<void>>[
        reconnects.listen(controller.add, onError: controller.addError),
        _resumeReconnect.stream.listen(
          controller.add,
          onError: controller.addError,
        ),
      ];
      controller.onCancel = () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      };
    });
  }

  /// Checks the network again when the app returns to the foreground.
  ///
  /// Android can miss a network change while the app is blocked in the
  /// background. A fresh check restores listeners that wait for a reconnect.
  static Future<void> refreshAfterAppResume() async {
    await isOffline();
  }

  /// Tells listeners that the network is back when a caller such as the
  /// offline guard already confirmed it.
  static void notifyReconnected() {
    _lastCheckOffline = false;
    _resumeReconnect.add(null);
  }

  /// Resets the remembered connectivity state for tests.
  static void debugReset() {
    _lastCheckOffline = false;
  }

  static Future<List<ConnectivityResult>> _check() async {
    final check = debugCheck;
    if (check != null) return check();
    return Connectivity().checkConnectivity();
  }

  static Future<bool> isOffline() async {
    try {
      final results = await _check().timeout(const Duration(seconds: 1));
      final offline = isOfflineResults(results);
      final wasOffline = _lastCheckOffline;
      _lastCheckOffline = offline;
      if (wasOffline && !offline) _resumeReconnect.add(null);
      return offline;
    } catch (_) {
      // If the system cannot tell us quickly, let the app try the network.
      return false;
    }
  }
}

bool isOfflineResults(List<ConnectivityResult> results) {
  return results.isEmpty ||
      results.every((result) => result == ConnectivityResult.none);
}
