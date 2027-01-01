part of '../media_player.dart';

mixin _MediaPlayerCrossfade on _MediaPlayerBase {
  @override
  Duration get _crossfadeDuration =>
      Duration(seconds: GetIt.I<SettingsManager>().crossfadeSeconds);

  /// Stops a running fade and puts the volume back to the user's level.
  void cancelCrossfade() => _cancelCrossfade();

  @override
  void _cancelCrossfade() {
    _fadeInGeneration++;
    _fadeInTimer?.cancel();
    _fadeInTimer = null;
    final base = _fadeOutBaseVolume ?? _fadeInBaseVolume;
    _fadeOutBaseVolume = null;
    _fadeInBaseVolume = null;
    if (base != null) unawaited(_player.setVolume(base));
  }

  /// Fades the ending track down during the last seconds set in the
  /// crossfade setting. The next track starts the fade-in.
  @override
  void _handleCrossfade(Duration position) {
    final fade = _crossfadeDuration;
    if (fade <= Duration.zero) {
      if (_fadeOutBaseVolume != null) _cancelCrossfade();
      return;
    }
    if (!_player.playing ||
        _loopMode.value == LoopMode.one ||
        !_player.hasNext) {
      return;
    }
    final total = _progressBarState.value.total;
    if (total <= Duration.zero) return;
    final remaining = total - position;
    if (remaining > fade) {
      // The user seeked back out of the fade zone. Restore the volume.
      if (_fadeOutBaseVolume != null) _cancelCrossfade();
      return;
    }
    if (remaining <= Duration.zero) return;
    final base = _fadeOutBaseVolume ??= _player.volume;
    final target = fadeVolume(
      baseVolume: base,
      remaining: remaining,
      fadeDuration: fade,
    );
    if ((_player.volume - target).abs() > 0.01) {
      unawaited(_player.setVolume(target));
    }
  }

  /// Raises the volume of the new track from zero after a fade-out.
  @override
  void _startFadeIn(double baseVolume) {
    _fadeInTimer?.cancel();
    final generation = ++_fadeInGeneration;
    _fadeInTimer = null;
    final fade = _crossfadeDuration;
    if (fade <= Duration.zero) {
      _fadeInBaseVolume = null;
      unawaited(_player.setVolume(baseVolume));
      return;
    }
    const stepMs = 100;
    final steps = (fade.inMilliseconds / stepMs).ceil();
    _fadeInBaseVolume = baseVolume;
    var step = 0;
    bool isCurrent(Timer timer) =>
        generation == _fadeInGeneration && identical(_fadeInTimer, timer);
    unawaited(
      _setFadeInVolume(
        generation,
        fadeInVolume(
          baseVolume: baseVolume,
          elapsedMs: 0,
          durationMs: fade.inMilliseconds,
        ),
      ),
    );
    // Schedule the next step after the current volume change completes, so
    // slow platform calls cannot overlap or clear a newer fade.
    void scheduleNext() {
      late final Timer timer;
      timer = Timer(const Duration(milliseconds: stepMs), () async {
        if (!isCurrent(timer)) return;
        step++;
        final volume = fadeInVolume(
          baseVolume: baseVolume,
          elapsedMs: step * stepMs,
          durationMs: fade.inMilliseconds,
        );
        final isLast = step >= steps;
        await _setFadeInVolume(generation, volume);
        if (!isCurrent(timer)) return;
        if (isLast) {
          timer.cancel();
          _fadeInTimer = null;
          _fadeInBaseVolume = null;
        } else {
          scheduleNext();
        }
      });
      _fadeInTimer = timer;
    }

    scheduleNext();
  }

  Future<void> _setFadeInVolume(int generation, double volume) async {
    if (generation != _fadeInGeneration) return;
    await _player.setVolume(volume);
  }
}
