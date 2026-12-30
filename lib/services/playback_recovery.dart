import 'dart:async';

/// What the user picks in the playback recovery dialog.
enum RecoveryAction { retry, stop }

/// How a playback recovery run ended.
enum RecoveryOutcome { recovered, stopped, cancelled }

/// Says if a track ended before its real end.
///
/// A stream cut by a network failure can report `completed` right after the
/// cut. A normal track ends at its duration, within [tolerance].
bool playbackEndedEarly(
  Duration current,
  Duration total, {
  Duration tolerance = const Duration(seconds: 5),
  Duration minLength = const Duration(seconds: 10),
}) {
  return total > minLength && current + tolerance < total;
}

/// Retries a failed playback load and asks the user when retries fail.
class PlaybackRecovery {
  /// Reloads the player and stops the attempt on the first playback error.
  ///
  /// just_audio reports some failures only on its error stream, and a failed
  /// load does not always finish. So the attempt also races the load against
  /// [errors], and checks for a late error for [lateErrorWindow].
  static Future<void> reloadOnce({
    required Future<void> Function() load,
    required Stream<Object> errors,
    required bool Function() isActive,
    Duration lateErrorWindow = const Duration(milliseconds: 600),
  }) async {
    Object? error;
    final firstError = Completer<Object>();
    final errorSub = errors.listen((e) {
      error ??= e;
      if (!firstError.isCompleted) firstError.complete(e);
    });
    try {
      final loadFuture = load();
      unawaited(loadFuture.catchError((Object _) {}));
      final streamedError = await Future.any<Object?>([
        loadFuture.then((_) => null),
        firstError.future,
      ]);
      if (streamedError != null) throw streamedError;
      // Wait a moment for a late error from the player.
      await Future<void>.delayed(lateErrorWindow);
      if (!isActive()) return;
      if (error != null) throw error!;
    } finally {
      await errorSub.cancel();
    }
  }

  /// Runs [reload] up to [maxAttempts] times, then asks the user.
  ///
  /// Picks Retry to start the attempts again, or Stop to pause playback and
  /// call [onStopped]. Stops at once when [isActive] becomes false, for
  /// example when the user starts another track.
  static Future<RecoveryOutcome> run({
    required Future<void> Function() reload,
    required bool Function() isActive,
    required Future<RecoveryAction?> Function() askAction,
    required void Function(Object error, StackTrace stackTrace, int attempt)
    onRetryFailed,
    required void Function() onStopped,
    FutureOr<void> Function()? pause,
    int maxAttempts = 2,
    Duration Function(int attempt)? delay,
  }) async {
    while (true) {
      for (var attempt = 1; attempt <= maxAttempts; attempt++) {
        final wait = delay?.call(attempt) ?? Duration(seconds: attempt);
        await Future<void>.delayed(wait);
        if (!isActive()) return RecoveryOutcome.cancelled;
        try {
          await reload();
          if (!isActive()) return RecoveryOutcome.cancelled;
          return RecoveryOutcome.recovered;
        } catch (e, s) {
          onRetryFailed(e, s, attempt);
        }
      }
      if (!isActive()) return RecoveryOutcome.cancelled;
      final action = await askAction();
      if (!isActive()) return RecoveryOutcome.cancelled;
      if (action == RecoveryAction.retry) continue;
      onStopped();
      try {
        await pause?.call();
      } catch (_) {}
      return RecoveryOutcome.stopped;
    }
  }
}
