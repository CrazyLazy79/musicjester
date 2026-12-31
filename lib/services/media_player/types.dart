part of '../media_player.dart';

class _PendingQueueRetry {
  final List<Map<String, dynamic>> songs;
  final int index;

  const _PendingQueueRetry({required this.songs, required this.index});
}

enum ButtonState { loading, paused, playing }

enum LoopState { off, all, one }

class ProgressBarState {
  Duration current;
  Duration buffered;
  Duration total;
  ProgressBarState({
    this.current = Duration.zero,
    this.buffered = Duration.zero,
    this.total = Duration.zero,
  });
}

extension on AndroidEqualizerParameters {
  Map<String, dynamic> toMap() {
    return {
      'maxDecibels': maxDecibels,
      'minDecibels': minDecibels,
      'bands': bands
          .map(
            (e) => {
              'centerFrequency': e.centerFrequency,
              'gain': e.gain,
              'index': e.index,
            },
          )
          .toList(),
    };
  }
}
