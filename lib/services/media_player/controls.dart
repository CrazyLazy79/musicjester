part of '../media_player.dart';

mixin _MediaPlayerControls on _MediaPlayerBase {
  void changeLoopMode() {
    switch (_loopMode.value) {
      case LoopMode.off:
        _loopMode.value = LoopMode.all;
        break;
      case LoopMode.all:
        _loopMode.value = LoopMode.one;
        break;
      default:
        _loopMode.value = LoopMode.off;
        break;
    }
    _player.setLoopMode(_loopMode.value);
  }

  Future<void> skipSilence(bool value) async {
    await _player.setSkipSilenceEnabled(value);
    GetIt.I<SettingsManager>().skipSilence = value;
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final value = speed.clamp(0.25, 2.0).toDouble();
    try {
      await _player.setSpeed(value);
    } catch (e) {
      AppLogger.error('playback', 'Could not set playback speed', error: e);
    }
  }

  void setTimer(Duration duration) => _sleepTimer.start(duration);

  void cancelTimer() => _sleepTimer.cancel();

  /// True when the player has at least one item in its queue.
  bool get hasQueue => _player.sequence.isNotEmpty;

  /// Pauses when playing. Otherwise plays only when the queue has an item,
  /// so a stopped player with an empty queue does not wait on play forever.
  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
      return;
    }
    if (hasQueue) await _player.play();
  }
}
