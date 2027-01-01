part of '../media_player.dart';

/// Result of a request to play one song.
enum PlaySongResult {
  /// The song started playing.
  started,

  /// This song could not start.
  failed,

  /// Another playback action replaced this request before it started.
  superseded,
}

mixin _MediaPlayerSongPlayback on _MediaPlayerBase {
  /// Starts [song] as the only queue item.
  Future<PlaySongResult> playSong(Map<String, dynamic> song) async {
    if (song['videoId'] == null) return PlaySongResult.failed;
    final session = _startSession();

    // clear sources and set the tapped song as the single source so it plays immediately
    try {
      _warmSong(Map<String, dynamic>.from(song));
      await _player.clearAudioSources();
      final source = await _getAudioSource(song);
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      await _player.setAudioSources([source]);
      await _player.play();
      return _sessionOutcome(session);
    } on OfflinePlaybackException {
      AppLogger.error(
        'playback',
        'Offline: could not start "${song['title']}"',
      );
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      _rememberPendingSong(song, session);
      _showPlaybackMessage(offlineSongMessage);
      return PlaySongResult.failed;
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not start "${song['title']}"',
        error: e,
        stackTrace: s,
      );
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      final offline = await NetworkStatus.isOffline();
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      if (offline) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return PlaySongResult.failed;
      }
      return _retrySong(song, session);
    }
  }

  PlaySongResult _sessionOutcome(Object session) => _isSessionValid(session)
      ? PlaySongResult.started
      : PlaySongResult.superseded;

  Future<PlaySongResult> _retrySong(
    Map<String, dynamic> song,
    Object session,
  ) async {
    for (var attempt = 1; attempt <= 2; attempt++) {
      await Future.delayed(Duration(seconds: attempt));
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      final offline = await NetworkStatus.isOffline();
      if (!_isSessionValid(session)) return PlaySongResult.superseded;
      if (offline) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return PlaySongResult.failed;
      }
      try {
        final source = await _getAudioSource(Map<String, dynamic>.from(song));
        if (!_isSessionValid(session)) return PlaySongResult.superseded;
        await _player.setAudioSources([source]);
        if (!_isSessionValid(session)) return PlaySongResult.superseded;
        await _player.play();
        return _sessionOutcome(session);
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Retry $attempt failed for "${song['title']}"',
          error: e,
          stackTrace: s,
        );
      }
    }
    if (!_isSessionValid(session)) return PlaySongResult.superseded;
    final offline = await NetworkStatus.isOffline();
    if (!_isSessionValid(session)) return PlaySongResult.superseded;
    _rememberPendingSong(song, session);
    _showPlaybackMessage(
      offline
          ? offlineSongMessage
          : 'Could not play "${song['title'] ?? 'this track'}". Check your connection.',
    );
    return PlaySongResult.failed;
  }
}
