part of '../media_player.dart';

mixin _MediaPlayerQueuePlayback on _MediaPlayerBase {
  Future<void> playNext(Map<String, dynamic> mediaItem) async {
    final operation = _startQueueOperation();
    try {
      // Case 1: A single video/song
      if (mediaItem['videoId'] != null) {
        final AudioSource audioSource;
        try {
          audioSource = await _getAudioSource(mediaItem);
        } on OfflinePlaybackException {
          if (_isQueueOperationValid(operation)) {
            _showPlaybackMessage(offlineSongMessage);
          }
          return;
        }

        // Determine insertion position
        final currentIndex = _player.currentIndex ?? -1;
        final sequenceLength = _player.sequence.length;
        final insertIndex = (currentIndex + 1).clamp(0, sequenceLength);

        if (!_isQueueOperationValid(operation)) return;
        // If player already has something in the queue
        if (sequenceLength > 0) {
          await _player.insertAudioSource(insertIndex, audioSource);
        } else {
          // If queue is empty, just set audio source
          await _player.setAudioSource(audioSource);
        }
      } else {
        // Case 2: Playlist
        List songs = await _getPlaylistSongs(
          mediaItem: mediaItem,
          session: operation,
          isNext: true,
        );
        if (!_isQueueOperationValid(operation)) return;
        await _addSongListToQueue(songs, isNext: true, session: operation);
      }
    } catch (e, s) {
      if (!_isQueueOperationValid(operation)) return;
      AppLogger.error(
        'playback',
        'Could not add a song to play next',
        error: e,
        stackTrace: s,
      );
      final message = await NetworkStatus.isOffline()
          ? offlineSongMessage
          : 'Could not add this song to the queue. Check your connection.';
      if (_isQueueOperationValid(operation)) _showPlaybackMessage(message);
    }
  }

  Future<void> playAll(List songs, {int index = 0, String? queueId}) async {
    final session = _startSession();
    try {
      await _player.clearAudioSources();

      // Build the source list. Offline, skip songs that need the network.
      final List<AudioSource> sources = [];
      final List<int> sourceOrder = [];
      if (await NetworkStatus.isOffline()) {
        for (var i = 0; i < songs.length; i++) {
          try {
            final source = await _getAudioSource(
              Map<String, dynamic>.from(songs[i]),
            );
            sources.add(source);
            sourceOrder.add(i);
          } on OfflinePlaybackException {
            // Not downloaded and needs the network. Skip this song.
          }
        }
        if (!_isSessionValid(session)) return;
        if (sources.isEmpty) {
          _showPlaybackMessage(offlineQueueMessage);
          return;
        }
      } else {
        final onlineSources = await _getAudioSources(songs);
        if (!_isSessionValid(session)) return;
        if (onlineSources.isEmpty) return;
        sources.addAll(onlineSources);
      }

      final startOriginal = songs.isEmpty
          ? 0
          : index.clamp(0, songs.length - 1);
      final int startIndex;
      if (sourceOrder.isEmpty) {
        startIndex = startOriginal.clamp(0, sources.length - 1);
      } else {
        final found = sourceOrder.indexOf(startOriginal);
        startIndex = found >= 0 ? found : 0;
      }
      if (sourceOrder.isNotEmpty && sources.length < songs.length) {
        _showPlaybackMessage('Offline: playing downloaded songs only.');
      }
      _warmSong(Map<String, dynamic>.from(songs[startOriginal]));
      try {
        await _player.setAudioSources(sources, initialIndex: startIndex);
        if (!_isSessionValid(session)) return;
        await _player.seek(Duration.zero, index: startIndex);
        if (!_player.playing) await _player.play();
        if (_isSessionValid(session)) _activeQueueId.value = queueId;
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Could not start queue item $startIndex',
          error: e,
          stackTrace: s,
        );
        if (!_isSessionValid(session)) return;
        _showPlaybackMessage('Playback failed. Could not start this queue.');
        unawaited(_recoverPlayback());
      }
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not build the playback queue',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage(
        await NetworkStatus.isOffline()
            ? offlineQueueMessage
            : 'Could not load this queue. Check your connection.',
      );
    }
  }

  Future<void> addToQueue(Map<String, dynamic> mediaItem) async {
    final operation = _startQueueOperation();
    try {
      // Case 1: A single video/song
      if (mediaItem['videoId'] != null) {
        final audioSource = await _getAudioSource(mediaItem);
        if (!_isQueueOperationValid(operation)) return;
        if (_player.sequence.isEmpty) {
          // If queue is empty, just set audio source
          await _player.setAudioSource(audioSource);
        } else {
          // If player already has something in the queue
          await _player.addAudioSource(audioSource);
        }
        // Case 2: Playlist
      } else {
        List songs = await _getPlaylistSongs(
          mediaItem: mediaItem,
          session: operation,
        );
        if (!_isQueueOperationValid(operation)) return;
        await _addSongListToQueue(songs, isNext: false, session: operation);
      }
    } catch (e, s) {
      if (!_isQueueOperationValid(operation)) return;
      AppLogger.error(
        'playback',
        'Could not add a song to the queue',
        error: e,
        stackTrace: s,
      );
      final message = await NetworkStatus.isOffline()
          ? offlineSongMessage
          : 'Could not add this song to the queue. Check your connection.';
      if (_isQueueOperationValid(operation)) _showPlaybackMessage(message);
    }
  }
}
