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
  }) => _fetchAndQueueSongsPage(
    videoId: videoId,
    playlistId: playlistId,
    params: params,
    radio: radio,
    shuffle: shuffle,
    isNext: isNext,
    maxContinuations: maxContinuations,
    session: session,
  );

  Future<List> _fetchAndQueueSongsPage({
    String? videoId,
    String? playlistId,
    String continuation = '',
    String? params,
    bool radio = false,
    bool shuffle = false,
    bool isNext = false,
    int offset = 0,
    int maxContinuations = 50, // playlist and albums with up to 24 * 51 songs
    Object? session,
  }) async {
    Map songs = await GetIt.I<YTMusic>().getNextSongList(
      videoId: videoId,
      playlistId: playlistId,
      continuation: continuation,
      params: params,
      radio: radio,
      shuffle: shuffle,
    );
    if (!_isSessionValid(session)) return [];
    if (songs["continuation"] != null && maxContinuations > 0) {
      final newOffset = offset + songs["contents"].length as int;
      _fetchAndQueueSongsPage(
        continuation: songs["continuation"],
        isNext: isNext,
        offset: newOffset,
        maxContinuations: maxContinuations - 1,
        session: session,
      ).then((s) async {
        if (!_isSessionValid(session)) return;
        await _addSongListToQueuePage(s, isNext: isNext, offset: newOffset);
      });
    }
    return songs["contents"];
  }

  @override
  Future<void> _addSongListToQueue(List songs, {bool isNext = false}) =>
      _addSongListToQueuePage(songs, isNext: isNext);

  Future<void> _addSongListToQueuePage(
    List songs, {
    bool isNext = false,
    int offset = 0,
  }) async {
    if (songs.isEmpty) return;

    // Convert your song objects into AudioSources
    final newSources = await _getAudioSources(songs);

    // Current queue length
    final queueLength = _player.sequence.length;
    if (queueLength > 0) {
      if (isNext) {
        // Insert immediately after the current index
        final currentIndex = _player.currentIndex ?? -1;
        int insertIndex = (currentIndex + offset + 1).clamp(0, queueLength);
        await _player.insertAudioSources(insertIndex, newSources);
      } else {
        // Append to the end
        await _player.addAudioSources(newSources);
      }
    } else {
      // If queue is empty, just set audio sources
      await _player.setAudioSources(newSources);
    }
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
          await _player.clearAudioSources();
          await _addSongListToQueue(songs);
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
