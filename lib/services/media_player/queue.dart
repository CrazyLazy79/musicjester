part of '../media_player.dart';

mixin _MediaPlayerQueue on _MediaPlayerBase {
  @override
  Future<List> _fetchAndQueueSongs({
    String? videoId,
    String? playlistId,
    String? params,
    bool radio = false,
    bool shuffle = false,
    bool isNext = false,
    int maxContinuations = 50,
    Object? session,
  }) async {
    final songs = await _fetchSongsPage(
      videoId: videoId,
      playlistId: playlistId,
      params: params,
      radio: radio,
      shuffle: shuffle,
    );
    if (!_isSessionValid(session)) return [];
    final contents = songs['contents'];
    if (contents is! List) return [];
    final continuation = songs['continuation'];
    if (continuation is String &&
        continuation.isNotEmpty &&
        contents.isNotEmpty &&
        maxContinuations > 0) {
      // Start later pages only after the caller has put the first page in the
      // queue, so the pages always keep their order.
      final key = session ?? this;
      _pendingContinuations
          .putIfAbsent(key, () => [])
          .add(
            (int? insertAt) => _loadContinuationPages(
              videoId: videoId,
              playlistId: playlistId,
              params: params,
              radio: radio,
              shuffle: shuffle,
              isNext: isNext,
              continuation: continuation,
              insertAt: insertAt,
              maxContinuations: maxContinuations,
              session: session,
            ),
          );
    }
    return contents;
  }

  Future<Map> _fetchSongsPage({
    String? videoId,
    String? playlistId,
    String continuation = '',
    String? params,
    bool radio = false,
    bool shuffle = false,
  }) => GetIt.I<YTMusic>().getNextSongList(
    videoId: videoId,
    playlistId: playlistId,
    continuation: continuation,
    params: params,
    radio: radio,
    shuffle: shuffle,
  );

  /// Loads later playlist pages one at a time, in order, without blocking the
  /// first page from playing.
  Future<void> _loadContinuationPages({
    String? videoId,
    String? playlistId,
    String? params,
    required bool radio,
    required bool shuffle,
    required bool isNext,
    required String continuation,
    required int? insertAt,
    required int maxContinuations,
    Object? session,
  }) async {
    var nextContinuation = continuation;
    var nextInsertAt = insertAt;
    var remaining = maxContinuations;
    while (remaining > 0 && _isSessionValid(session)) {
      final Map page;
      try {
        page = await _fetchSongsPage(
          videoId: videoId,
          playlistId: playlistId,
          continuation: nextContinuation,
          params: params,
          radio: radio,
          shuffle: shuffle,
        );
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Could not load the next playlist page',
          error: e,
          stackTrace: s,
        );
        return;
      }
      if (!_isSessionValid(session)) return;
      final contents = page['contents'];
      if (contents is! List || contents.isEmpty) return;
      try {
        final next = await _addSongListToQueuePage(
          contents,
          isNext: isNext,
          insertAt: nextInsertAt,
          session: session,
        );
        if (next != null) nextInsertAt = next;
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Could not add the next playlist page to the queue',
          error: e,
          stackTrace: s,
        );
        return;
      }
      if (!_isSessionValid(session)) return;
      final next = page['continuation'];
      if (next is! String || next.isEmpty) return;
      nextContinuation = next;
      remaining--;
    }
  }

  @override
  Future<void> _addSongListToQueue(
    List songs, {
    bool isNext = false,
    Object? session,
  }) async {
    await _addSongListToQueuePage(songs, isNext: isNext, session: session);
  }

  /// Adds one page of songs and returns the insert position for the next
  /// page when [isNext] is true, so later pages stay after the earlier ones
  /// even if the current song changes while they load.
  Future<int?> _addSongListToQueuePage(
    List songs, {
    bool isNext = false,
    int? insertAt,
    Object? session,
  }) async {
    if (songs.isEmpty) return null;
    if (session != null && !_isSessionValid(session)) return null;

    // Convert your song objects into AudioSources
    final newSources = await _getAudioSources(songs);
    // The user may have started another queue while sources were loading.
    if (session != null && !_isSessionValid(session)) return null;

    int? nextInsertAt;
    // Current queue length
    final queueLength = _player.sequence.length;
    if (queueLength > 0) {
      if (isNext) {
        // Insert after the current song on the first page, and after the
        // earlier pages on the later pages.
        final int insertIndex;
        if (insertAt != null) {
          insertIndex = insertAt.clamp(0, queueLength);
        } else {
          final currentIndex = _player.currentIndex ?? -1;
          insertIndex = (currentIndex + 1).clamp(0, queueLength);
        }
        await _player.insertAudioSources(insertIndex, newSources);
        nextInsertAt = insertIndex + newSources.length;
      } else {
        // Append to the end
        await _player.addAudioSources(newSources);
      }
    } else {
      // If queue is empty, just set audio sources
      await _player.setAudioSources(newSources);
      if (isNext) nextInsertAt = newSources.length;
    }
    if (session != null && !_isSessionValid(session)) return nextInsertAt;
    final pending = _pendingContinuations.remove(session ?? this);
    if (pending != null) {
      for (final start in pending) {
        if (session == null || _isSessionValid(session)) {
          unawaited(start(nextInsertAt));
        }
      }
    }
    return nextInsertAt;
  }

  @override
  void _listenToAutofetch() {
    _listen(player.playerStateStream, (state) async {
      if (state.processingState == ProcessingState.completed &&
          _songList.isNotEmpty &&
          !_recovering &&
          !_playbackEndedEarly() &&
          songSourceOf(currentSongNotifier.value?.extras).supportsAutofetch &&
          GetIt.I<SettingsManager>().autofetchSongs) {
        final session = _startSession();
        try {
          List songs = await _fetchAndQueueSongs(
            videoId: _songList[_currentIndex.value ?? 0].tag.id,
            maxContinuations: 0,
            session: session,
          );
          if (!_isSessionValid(session)) return;
          if (songs.isNotEmpty) songs.removeAt(0);
          if (songs.isEmpty) return;
          // Load the new songs before clearing the finished queue.
          final newSources = await _getAudioSources(songs);
          if (!_isSessionValid(session)) return;
          if (newSources.isEmpty) return;
          await _player.clearAudioSources();
          await _player.setAudioSources(newSources);
          if (!_isSessionValid(session)) return;
          await _player.play();
        } catch (e, s) {
          AppLogger.error(
            'playback',
            'Could not autofetch more songs',
            error: e,
            stackTrace: s,
          );
        }
      }
    });
  }
}
