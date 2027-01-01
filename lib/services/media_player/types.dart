part of '../media_player.dart';

class _PendingQueueRetry {
  final List<Map<String, dynamic>> songs;
  final int index;
  final Duration position;

  const _PendingQueueRetry({
    required this.songs,
    required this.index,
    required this.position,
  });
}

/// Checks that a queue change still belongs to the current playback session.
/// Queue changes must not replace the playback session.
class _QueueOperationToken {
  const _QueueOperationToken(this.playbackGeneration);

  final int playbackGeneration;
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
