import 'package:get_it/get_it.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../utils/song_source.dart';
import 'lastfm_service.dart';

/// Sends "now playing" updates and scrobbles for the current track.
class ScrobbleTracker {
  MediaItem? _item;
  bool _scrobbled = false;
  DateTime? _startedAt;
  int? _nowPlayingDurationSeconds;

  void reset() {
    _item = null;
    _scrobbled = false;
    _startedAt = null;
    _nowPlayingDurationSeconds = null;
  }

  /// Starts tracking [item] when it can be scrobbled.
  void start(MediaItem item) {
    reset();
    // Radio stations have no track artist to scrobble.
    if (!songSourceOf(item.extras).supportsScrobbling) return;

    final artist = item.artist?.trim();
    if (artist == null || artist.isEmpty) return;
    if (!GetIt.I.isRegistered<LastFmService>()) return;

    _item = item;
    _startedAt = DateTime.now();
    final knownDuration = item.duration?.inSeconds;
    if (knownDuration != null && knownDuration > 0) {
      _nowPlayingDurationSeconds = knownDuration;
    }
    _sendNowPlaying();
  }

  void updateDuration(Duration? duration) {
    if (_item == null || _nowPlayingDurationSeconds != null) return;
    if (duration == null || duration.inSeconds <= 0) return;
    _nowPlayingDurationSeconds = duration.inSeconds;
    _sendNowPlaying();
  }

  /// Sends the scrobble once when enough of the track has played.
  void maybeScrobble(
    Duration position, {
    required bool playing,
    Duration? totalDuration,
  }) {
    final item = _item;
    if (item == null || _scrobbled || !playing) return;
    if (!GetIt.I.isRegistered<LastFmService>()) return;

    updateDuration(totalDuration);
    final totalSeconds = totalDuration?.inSeconds;
    final durationSeconds = totalSeconds != null && totalSeconds > 0
        ? totalSeconds
        : _nowPlayingDurationSeconds;
    if (!LastFmService.shouldScrobble(
      positionSeconds: position.inSeconds,
      durationSeconds: durationSeconds,
    )) {
      return;
    }

    _scrobbled = true;
    final artist = item.artist?.trim();
    if (artist == null || artist.isEmpty) return;

    GetIt.I<LastFmService>().scrobble(
      artist: artist,
      title: item.title,
      album: item.album,
      durationSeconds: durationSeconds,
      playedAt: _startedAt,
    );
  }

  void _sendNowPlaying() {
    final item = _item;
    if (item == null) return;
    final artist = item.artist?.trim();
    if (artist == null || artist.isEmpty) return;
    if (!GetIt.I.isRegistered<LastFmService>()) return;
    GetIt.I<LastFmService>().updateNowPlaying(
      artist: artist,
      title: item.title,
      album: item.album,
      durationSeconds: _nowPlayingDurationSeconds ?? item.duration?.inSeconds,
    );
  }
}
