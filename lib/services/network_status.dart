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

  /// Gives an event when the device gets a network connection.
  ///
  /// Offline results are ignored. An unavailable platform stream gives no
  /// events and does not stop the app.
  static Stream<void> get onReconnect {
    final debug = debugChanges;
    if (debug != null) {
      return debug.where((results) => !isOfflineResults(results)).map((_) {});
    }
    try {
      return Connectivity().onConnectivityChanged
          .where((results) => !isOfflineResults(results))
          .map((_) {});
    } catch (_) {
      return const Stream<void>.empty();
    }
  }

  static Future<List<ConnectivityResult>> _check() async {
    final check = debugCheck;
    if (check != null) return check();
    return Connectivity().checkConnectivity();
  }

  static Future<bool> isOffline() async {
    try {
      final results = await _check().timeout(const Duration(seconds: 1));
      return isOfflineResults(results);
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
