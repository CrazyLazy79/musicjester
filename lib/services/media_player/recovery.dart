part of '../media_player.dart';

mixin _MediaPlayerRecovery on _MediaPlayerBase {
  @override
  Future<void> _retryAfterReconnect() async {
    if (_recovering || await NetworkStatus.isOffline()) return;
    final queueRetry = _pendingQueueRetry;
    if (queueRetry != null) {
      _pendingQueueRetry = null;
      await _recoverPlaybackWith(
        songs: queueRetry.songs,
        index: queueRetry.index,
        initialPosition: queueRetry.position,
      );
      return;
    }
    final song = _pendingSongRetry;
    final session = _pendingSongSession;
    if (song == null || session == null) return;
    _pendingSongRetry = null;
    _pendingSongSession = null;
    if (!_isSessionValid(session)) return;
    await _playPendingSong(song, session);
  }

  Future<void> _playPendingSong(
    Map<String, dynamic> song,
    Object session,
  ) async {
    try {
      _warmSong(Map<String, dynamic>.from(song));
      final source = await _getAudioSource(Map<String, dynamic>.from(song));
      if (!_isSessionValid(session)) return;
      await _player.setAudioSources([source]);
      if (!_isSessionValid(session)) return;
      await _player.play();
      _showPlaybackMessage(
        'Back online. Playing "${song['title'] ?? 'this track'}".',
      );
    } on OfflinePlaybackException {
      _rememberPendingSong(song, session);
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        return;
      }
      AppLogger.error(
        'playback',
        'Could not reload "${song['title']}" after reconnect',
        error: e,
        stackTrace: s,
      );
      _rememberPendingSong(song, session);
    }
  }

  Future<RecoveryAction?> _askRecoveryAction(String title) async {
    final context = appNavigatorKey.currentContext;
    if (context == null) return RecoveryAction.stop;
    return showDialog<RecoveryAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text('Could not play "$title"'),
        content: const Text('Retry the track, or stop playback.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, RecoveryAction.stop),
            child: const Text('Stop'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, RecoveryAction.retry),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Future<void> _recoverPlayback() => _recoverPlaybackWith();

  Future<void> _recoverPlaybackWith({
    List<Map<String, dynamic>>? songs,
    int? index,
    Duration? initialPosition,
  }) async {
    if (_recovering) return;
    _recovering = true;
    try {
      final queue = songs ?? _queueSongs();
      final trackIndex = index ?? _currentIndex.value;
      if (queue == null || queue.isEmpty || trackIndex == null) return;
      if (trackIndex < 0 || trackIndex >= queue.length) return;
      final title = queue[trackIndex]['title']?.toString() ?? 'this track';
      final resumePosition = initialPosition ?? _player.position;
      if (await NetworkStatus.isOffline()) {
        _pendingQueueRetry = _PendingQueueRetry(
          songs: queue,
          index: trackIndex,
          position: resumePosition,
        );
        try {
          await _player.pause();
        } catch (_) {}
        _showPlaybackMessage(
          'You are offline. Playback will resume when the network returns.',
        );
        return;
      }
      final session = _startSession();
      var deferredOffline = false;
      try {
        await PlaybackRecovery.run(
          isActive: () => _isSessionValid(session),
          reload: () async {
            final sources = await _getAudioSources(queue);
            if (!_isSessionValid(session)) return;
            // Reload the whole queue at the same index.
            await PlaybackRecovery.reloadOnce(
              load: () async {
                await _player.setAudioSources(
                  sources,
                  initialIndex: trackIndex,
                  initialPosition: resumePosition,
                );
                if (!_isSessionValid(session)) return;
                await _player.play();
              },
              // just_audio reports playback failures on errorStream. They do
              // not come as errors on playbackEventStream.
              errors: _player.errorStream,
              isActive: () => _isSessionValid(session),
            );
          },
          askAction: () async {
            if (await NetworkStatus.isOffline()) {
              deferredOffline = true;
              _pendingQueueRetry = _PendingQueueRetry(
                songs: queue,
                index: trackIndex,
                position: resumePosition,
              );
              return RecoveryAction.stop;
            }
            return _askRecoveryAction(title);
          },
          onRetryFailed: (error, stackTrace, attempt) {
            AppLogger.error(
              'playback',
              'Retry $attempt failed for $title',
              error: error,
              stackTrace: stackTrace,
            );
          },
          onStopped: () {
            if (!deferredOffline) {
              _showPlaybackMessage('Playback stopped. Check your connection.');
            }
          },
          pause: () => _player.pause(),
        );
      } finally {
        if (deferredOffline) {
          _showPlaybackMessage(
            'You are offline. Playback will resume when the network returns.',
          );
        }
      }
    } finally {
      _recovering = false;
      if (_pendingQueueRetry != null) {
        unawaited(_retryDeferredAfterRecovery());
      }
    }
  }

  Future<void> _retryDeferredAfterRecovery() async {
    await Future<void>.delayed(Duration.zero);
    if (_recovering || _pendingQueueRetry == null) return;
    if (await NetworkStatus.isOffline()) return;
    await _retryAfterReconnect();
  }
}
