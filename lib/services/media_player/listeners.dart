part of '../media_player.dart';

mixin _MediaPlayerListeners on _MediaPlayerBase {
  @override
  void _listenToChangesInPlaylist() {
    _listen(_player.sequenceStream, (playlist) {
      final List<IndexedAudioSource> newList = (playlist)
          .cast<IndexedAudioSource>();

      if (listEquals(newList, _songList)) return;

      final bool shouldAdd = (_songList.isEmpty && newList.isNotEmpty);

      if (newList.isEmpty) {
        _currentSongNotifier.value = null;
        _currentIndex.value = null;
        _songList = [];
      } else {
        _songList = newList;

        final playerIndex = _player.currentIndex;
        final currentIndex =
            (playerIndex != null &&
                playerIndex >= 0 &&
                playerIndex < _songList.length)
            ? playerIndex
            : (_currentIndex.value ?? 0).clamp(0, _songList.length - 1).toInt();
        _currentIndex.value = currentIndex;
        _latePrefetchVideoId = null;
        _currentSongNotifier.value = (_songList.length > currentIndex)
            ? _songList[currentIndex].tag
            : null;
      }

      if (shouldAdd == true &&
          _currentSongNotifier.value != null &&
          shouldAddPlaybackHistory(
            songSourceOf(_currentSongNotifier.value!.extras),
            restoringSavedQueue: _suppressHistory,
          )) {
        addHistory(_currentSongNotifier.value!.extras!);
      }

      _prefetchAroundCurrent();
      notifyListeners();
    });
  }

  @override
  void _listenToPlaybackState() {
    _listen(_player.playerStateStream, (event) {
      final isPlaying = event.playing;
      final processingState = event.processingState;
      if (processingState == ProcessingState.loading ||
          processingState == ProcessingState.buffering) {
        _buttonState.value = ButtonState.loading;
      } else if (!isPlaying || processingState == ProcessingState.idle) {
        _buttonState.value = ButtonState.paused;
      } else if (processingState != ProcessingState.completed) {
        _buttonState.value = ButtonState.playing;
      } else {
        if (_playbackEndedEarly()) {
          final progress = _progressBarState.value;
          AppLogger.error(
            'playback',
            'Playback ended early',
            error:
                'position ${progress.current.inSeconds}s of ${progress.total.inSeconds}s',
          );
          unawaited(_recoverPlayback());
        } else {
          _player.seek(Duration.zero);
          _player.pause();
        }
      }
      if (!isPlaying) _savePlaybackState(force: true);
    });
    // just_audio reports playback failures on errorStream. They do not come
    // as errors on playbackEventStream.
    _listen(
      _player.errorStream,
      (error) {
        AppLogger.error('playback', 'Playback error', error: error);
        _recoverPlayback();
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error(
          'playback',
          'Playback error stream failed',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
  }

  /// A stream cut by a network failure can end with `completed` long before
  /// the track is over. Treat that as a playback failure, not a normal end.
  @override
  bool _playbackEndedEarly() {
    final progress = _progressBarState.value;
    return playbackEndedEarly(progress.current, progress.total);
  }

  @override
  void _listenToCurrentPosition() {
    _listen(_player.positionStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.current != position) {
        _progressBarState.value = ProgressBarState(
          current: position,
          buffered: oldState.buffered,
          total: oldState.total,
        );
      }
      _scrobble.maybeScrobble(
        position,
        playing: _player.playing,
        totalDuration: _player.duration,
      );
      _prefetchNextNearEnd(position);
      _handleCrossfade(position);
      _savePlaybackState();
    });
  }

  @override
  void _listenToBufferedPosition() {
    _listen(_player.bufferedPositionStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.buffered != position) {
        _progressBarState.value = ProgressBarState(
          current: oldState.current,
          buffered: position,
          total: oldState.total,
        );
      }
    });
  }

  @override
  void _listenToTotalDuration() {
    _listen(_player.durationStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.total != position) {
        _progressBarState.value = ProgressBarState(
          current: oldState.current,
          buffered: oldState.buffered,
          total: position ?? Duration.zero,
        );
      }
      _scrobble.updateDuration(position);
    });
  }

  @override
  void _listenToShuffle() {
    _listen(_player.shuffleModeEnabledStream, (data) {
      _shuffleModeEnabled = data;
      notifyListeners();
    });
  }

  @override
  void _listenToChangesInSong() {
    _listen(_player.currentIndexStream, (index) {
      if (_songList.isNotEmpty && _currentIndex.value != index) {
        final fadeBase = _fadeOutBaseVolume;
        _fadeOutBaseVolume = null;
        if (fadeBase != null && _crossfadeDuration > Duration.zero) {
          _startFadeIn(fadeBase);
        }
        _currentIndex.value = index;
        _currentSongNotifier.value =
            index != null && _songList.isNotEmpty && index < _songList.length
            ? _songList[index].tag
            : null;
        if (_songList.isNotEmpty && _currentIndex.value != null) {
          final MediaItem item = _songList[_currentIndex.value!].tag;
          if (shouldAddPlaybackHistory(
            songSourceOf(item.extras),
            restoringSavedQueue: _suppressHistory,
          )) {
            addHistory(item.extras!);
          }
          _scrobble.start(item);
        }
        _latePrefetchVideoId = null;
        _savePlaybackState(force: true, positionMs: 0);
        _prefetchAroundCurrent();
        notifyListeners();
      }
    });
  }
}
