part of '../media_player.dart';

mixin _MediaPlayerSavedQueue on _MediaPlayerBase {
  @override
  Future<void> _loadPlaybackState() async {
    final sessions = await _sessionStore.load();
    if (_disposed || sessions.isEmpty) return;
    _savedSessions = sessions;
    _pendingSavedPlaybacks = List.of(sessions);
    notifyListeners();
    final latest = SavedPlayback.latestToRestore(sessions);
    if (latest == null) return;
    _pendingSavedPlaybacks.clear();
    final restored = await _loadSavedPlayback(latest, play: false);
    if (_disposed) return;
    _showPlaybackMessage(
      restored
          ? 'Restored saved queue.'
          : 'Could not restore the saved queue. It is kept in Saved queues.',
    );
    notifyListeners();
  }

  Future<void> _storeSavedSessions() => _sessionStore.save(_savedSessions);

  @override
  void _savePlaybackState({bool force = false, int? positionMs}) {
    if (_sessionStore.box == null) return;
    final songs = _queueSongs();
    final index = _currentIndex.value;
    if (songs == null || index == null || index < 0 || index >= songs.length) {
      return;
    }
    // Only songs that can be resumed later are saved.
    if (!canSavePlaybackQueue(songs)) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastSavedAt) < const Duration(seconds: 5)) {
      return;
    }
    _lastSavedAt = now;
    final saved = SavedPlayback(
      songs: songs.map(songForStorage).toList(),
      index: index,
      positionMs: positionMs ?? _player.position.inMilliseconds,
    );
    _savedSessions.removeWhere((session) => session.queueKey == saved.queueKey);
    _savedSessions.insert(0, saved);
    if (_savedSessions.length > 5) {
      _savedSessions = _savedSessions.sublist(0, 5);
    }
    unawaited(_storeSavedSessions());
  }

  /// Hides the startup prompt but keeps saved queues for later.
  void dismissSavedPlaybackPrompt() {
    _pendingSavedPlaybacks.clear();
    notifyListeners();
  }

  Future<void> forgetSavedPlayback(SavedPlayback saved) async {
    _savedSessions.removeWhere((session) => session.queueKey == saved.queueKey);
    _pendingSavedPlaybacks.removeWhere(
      (session) => session.queueKey == saved.queueKey,
    );
    await _storeSavedSessions();
    notifyListeners();
  }

  Future<void> resumeSavedPlayback([SavedPlayback? target]) async {
    final saved = target ?? pendingSavedPlayback;
    if (saved == null) return;
    _pendingSavedPlaybacks.clear();
    final restored = await _loadSavedPlayback(saved, play: true);
    _showPlaybackMessage(
      restored
          ? 'Continuing saved playback.'
          : 'Could not resume the saved queue.',
    );
    notifyListeners();
  }

  /// Loads a saved queue at its saved track and position. Songs that cannot
  /// load now are skipped; the full saved queue stays in Saved queues.
  Future<bool> _loadSavedPlayback(
    SavedPlayback saved, {
    required bool play,
  }) async {
    final session = _startSession();
    final suppressHistory = !play;
    if (suppressHistory) _suppressHistory = true;
    try {
      final songs = saved.songs
          .map((song) => Map<String, dynamic>.from(song))
          .toList();
      if (songs.isEmpty) return false;
      final sources = <AudioSource>[];
      final originalIndices = <int>[];
      for (var i = 0; i < songs.length; i++) {
        try {
          final source = await _getAudioSource(songs[i]);
          sources.add(source);
          originalIndices.add(i);
        } catch (e, s) {
          AppLogger.error(
            'playback',
            'Could not load saved song "${songs[i]['title']}"',
            error: e,
            stackTrace: s,
          );
        }
      }
      if (!_isSessionValid(session)) return false;
      if (sources.isEmpty) return false;
      final savedIndex = saved.index.clamp(0, songs.length - 1);
      final startIndex = restoredQueueIndex(originalIndices, savedIndex);
      final exactTrack = originalIndices[startIndex] == savedIndex;
      final positionMs = exactTrack ? saved.positionMs : 0;
      final startSong = songs[originalIndices[startIndex]];
      _warmSong(Map<String, dynamic>.from(startSong));
      await _player.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration(milliseconds: positionMs),
      );
      if (!_isSessionValid(session)) return false;
      if (play) await _player.play();
      _savePlaybackState(force: true, positionMs: positionMs);
      return true;
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not restore saved playback',
        error: e,
        stackTrace: s,
      );
      return false;
    } finally {
      if (suppressHistory) {
        // Let the initial queue and track events finish before history is on.
        await Future<void>.delayed(Duration.zero);
        _suppressHistory = false;
      }
    }
  }
}
