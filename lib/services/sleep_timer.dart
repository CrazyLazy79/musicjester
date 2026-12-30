import 'dart:async';

import 'package:flutter/foundation.dart';

/// Counts down a sleep timer and fades the volume in the last 10 seconds.
class SleepTimer {
  SleepTimer({
    required this.readVolume,
    required this.setVolume,
    required this.pause,
    this.onTick,
    this.tick = const Duration(seconds: 1),
  });

  final double Function() readVolume;
  final Future<void> Function(double volume) setVolume;
  final Future<void> Function() pause;
  final VoidCallback? onTick;

  /// Time between countdown steps. One step counts as one second.
  final Duration tick;

  final ValueNotifier<Duration?> duration = ValueNotifier(null);
  Timer? _timer;
  double _baseVolume = 1.0;
  bool _fading = false;

  void start(Duration length) {
    // Keep the volume from before a fade when the timer is set again.
    final previousBase = _baseVolume;
    final wasFading = _fading;
    _restoreVolume();
    _timer?.cancel();
    var seconds = length.inSeconds;
    if (seconds <= 0) {
      cancel();
      return;
    }
    _baseVolume = wasFading ? previousBase : readVolume();
    _fading = false;
    duration.value = Duration(seconds: seconds);
    _timer = Timer.periodic(tick, (timer) {
      seconds--;
      duration.value = Duration(seconds: seconds);
      const fadeSeconds = 10;
      if (seconds <= 0) {
        cancel();
        unawaited(pause().catchError((_) {}));
        return;
      } else if (seconds <= fadeSeconds) {
        _fading = true;
        final volume = _baseVolume * (seconds / fadeSeconds);
        unawaited(setVolume(volume).catchError((_) {}));
      }
      onTick?.call();
    });
    onTick?.call();
  }

  void _restoreVolume() {
    if (!_fading) return;
    _fading = false;
    unawaited(setVolume(_baseVolume).catchError((_) {}));
  }

  void cancel() {
    duration.value = null;
    _timer?.cancel();
    _timer = null;
    _restoreVolume();
    onTick?.call();
  }
}
