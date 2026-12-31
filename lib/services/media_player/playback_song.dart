part of '../media_player.dart';

mixin _MediaPlayerSongPlayback on _MediaPlayerBase {
  Future<void> playSong(Map<String, dynamic> song) async {
    if (song['videoId'] == null) return;
    final session = _startSession();

    // clear sources and set the tapped song as the single source so it plays immediately
    try {
      _warmSong(Map<String, dynamic>.from(song));
      await _player.clearAudioSources();
      final source = await _getAudioSource(song);
      if (!_isSessionValid(session)) return;
      await _player.setAudioSources([source]);
      await _player.play();
    } on OfflinePlaybackException {
      AppLogger.error(
        'playback',
        'Offline: could not start "${song['title']}"',
      );
      if (!_isSessionValid(session)) return;
      _rememberPendingSong(song, session);
      _showPlaybackMessage(offlineSongMessage);
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not start "${song['title']}"',
        error: e,
        stackTrace: s,
      );
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return;
      }
      await _retrySong(song, session);
    }
  }

  Future<void> _retrySong(Map<String, dynamic> song, Object session) async {
    for (var attempt = 1; attempt <= 2; attempt++) {
      await Future.delayed(Duration(seconds: attempt));
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return;
      }
      try {
        final source = await _getAudioSource(Map<String, dynamic>.from(song));
        if (!_isSessionValid(session)) return;
        await _player.setAudioSources([source]);
        if (!_isSessionValid(session)) return;
        await _player.play();
        return;
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Retry $attempt failed for "${song['title']}"',
          error: e,
          stackTrace: s,
        );
      }
    }
    if (!_isSessionValid(session)) return;
    _rememberPendingSong(song, session);
    if (await NetworkStatus.isOffline()) {
      _showPlaybackMessage(offlineSongMessage);
      return;
    }
    _showPlaybackMessage(
      'Could not play "${song['title'] ?? 'this track'}". Check your connection.',
    );
  }
}
