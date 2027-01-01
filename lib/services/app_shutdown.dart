import 'dart:async';

import 'app_logger.dart';

/// Runs named close actions once and keeps going when one action fails.
class AppShutdown {
  AppShutdown(
    this._steps, {
    void Function(String name, Object error, StackTrace stackTrace)? onError,
  }) : _onError = onError ?? _logError;

  final List<(String, FutureOr<void> Function())> _steps;
  final void Function(String name, Object error, StackTrace stackTrace)
  _onError;
  Future<void>? _future;

  /// Runs the close actions. Later calls wait for or reuse the first run.
  Future<void> close() => _future ??= _run();

  Future<void> _run() async {
    for (final (name, action) in _steps) {
      try {
        await action();
      } catch (e, s) {
        _onError(name, e, s);
      }
    }
  }

  static void _logError(String name, Object error, StackTrace stackTrace) {
    AppLogger.error(
      name,
      'Could not close service',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
