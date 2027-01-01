part of '../media_player.dart';

mixin _MediaPlayerRelatedPlayback on _MediaPlayerBase {
  Future<void> startRelated(
    Map<String, dynamic> song, {
    bool radio = false,
    bool shuffle = false,
    bool isArtist = false,
  }) async {
    final session = _startSession();
    try {
      final AudioSource? seedSource = isArtist
          ? null
          : await _getAudioSource(song);
      if (!_isSessionValid(session)) return;
      List songs = await _fetchAndQueueSongs(
        videoId: song['videoId'],
        playlistId: song['playlistRadioId'],
        radio: radio,
        shuffle: shuffle,
        maxContinuations: 0,
        session: session,
      );
      if (!_isSessionValid(session)) return;
      if (songs.isNotEmpty) songs.removeAt(0);
      final relatedSources = songs.isEmpty
          ? <AudioSource>[]
          : await _getAudioSources(songs);
      if (!_isSessionValid(session)) return;
      if (seedSource == null && relatedSources.isEmpty) {
        throw Exception('No related songs found.');
      }
      // Replace the old queue only after the new sources are ready.
      await _player.clearAudioSources();
      if (seedSource != null) {
        await _player.setAudioSource(seedSource);
        if (relatedSources.isNotEmpty) {
          await _player.addAudioSources(relatedSources);
        }
      } else {
        await _player.setAudioSources(relatedSources);
      }
      if (!_isSessionValid(session)) return;
      await _player.play();
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not start related playback',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage('Could not start the radio. Check your connection.');
    }
  }

  Future<void> startPlaylistSongs(Map endpoint, {bool shuffle = false}) async {
    final session = _startSession();
    try {
      List songs = await _fetchAndQueueSongs(
        playlistId: endpoint['playlistId'],
        params: endpoint['params'],
        maxContinuations: endpoint['type'] == 'ARTIST' ? 0 : 50,
        session: session,
      );
      if (!_isSessionValid(session)) return;
      if (songs.isEmpty) {
        throw Exception('No songs found for this playlist.');
      }
      if (shuffle && songs.length > 1) {
        songs = List.of(songs)..shuffle();
      }
      // Build the sources before clearing the queue that is playing.
      final sources = await _getAudioSources(songs);
      if (!_isSessionValid(session)) return;
      if (sources.isEmpty) {
        throw Exception('No songs found for this playlist.');
      }
      await _player.clearAudioSources();
      await _player.setAudioSources(sources);
      if (!_isSessionValid(session)) return;
      final pending = _pendingContinuations.remove(session);
      if (pending != null) {
        for (final start in pending) {
          if (_isSessionValid(session)) unawaited(start(null));
        }
      }
      await _player.play();
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not start playlist playback',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage(
        'Could not start this playlist. Check your connection.',
      );
    }
  }

  Future<void> stop() async {
    _playbackGeneration++;
    _pendingContinuations.clear();
    _clearPendingRetries();
    _activeSession = null;
    _activeQueueId.value = null;
    _cancelCrossfade();
    // Keep saved queues so they can still be resumed after a restart.
    await _player.stop();
    await _player.clearAudioSources();
    await _player.seek(Duration.zero, index: 0);
    _currentIndex.value = null;
    _currentSongNotifier.value = null;
    _prefetchedNextVideoId = null;
    _latePrefetchVideoId = null;
    notifyListeners();
  }
}
