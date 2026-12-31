part of '../media_player.dart';

mixin _MediaPlayerPrefetch on _MediaPlayerBase {
  bool _isYouTubeSong(Map<String, dynamic> song) =>
      songSourceOf(song) == SongSource.youtube;

  bool _isDownloadedSong(Map<String, dynamic> song) {
    final download = GetIt.I<DownloadManager>().getDownload(song['videoId']);
    return download != null &&
        download['status'] == 'DOWNLOADED' &&
        download['path'] != null;
  }

  /// Resolves the YouTube audio address now, and optionally saves the first
  /// bytes, so playback does not wait for this lookup later.
  @override
  void _warmSong(Map<String, dynamic>? song) => _warmSongWith(song);

  void _warmSongWith(Map<String, dynamic>? song, {bool preload = false}) {
    if (song == null || !_isYouTubeSong(song) || _isDownloadedSong(song)) {
      return;
    }
    final videoId = song['videoId']?.toString() ?? '';
    if (videoId.isEmpty) return;
    final quality = GetIt.I<SettingsManager>().streamingQuality.name
        .toLowerCase();
    if (preload) {
      unawaited(prefetchAudioStream(videoId, quality: quality));
    } else {
      unawaited(() async {
        try {
          await resolveAudioStream(videoId, quality: quality);
        } catch (_) {
          // The normal playback path will try again.
        }
      }());
    }
  }

  /// Resolves the YouTube audio address for [song] now, so playback can
  /// start faster when the user taps it.
  void warmSongForPlayback(Map<String, dynamic>? song) {
    _warmSong(song);
  }

  /// Warms the current YouTube song and preloads the next song in the queue.
  @override
  void _prefetchAroundCurrent() {
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index >= songs.length) return;
    _warmSong(songs[index]);
    _prefetchNextInQueue();
  }

  /// Preloads the first bytes of the queue item after the current song, so it
  /// can start quickly when the current song ends.
  void _prefetchNextInQueue({bool retry = false}) {
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index + 1 >= songs.length) return;
    final next = songs[index + 1];
    if (!_isYouTubeSong(next) || _isDownloadedSong(next)) return;
    final videoId = next['videoId']?.toString() ?? '';
    if (videoId.isEmpty) return;
    if (!retry && _prefetchedNextVideoId == videoId) return;
    _prefetchedNextVideoId = videoId;
    _warmSongWith(next, preload: true);
  }

  /// If the prefetch at the start of the track did not work, try again near
  /// the end of the current song. Each track gets one late retry.
  @override
  void _prefetchNextNearEnd(Duration position) {
    final total = _progressBarState.value.total;
    if (total <= Duration.zero || position <= Duration.zero) return;
    final remaining = total - position;
    if (remaining <= Duration.zero || remaining > const Duration(seconds: 20)) {
      return;
    }
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index + 1 >= songs.length) return;
    final next = songs[index + 1];
    if (!_isYouTubeSong(next) || _isDownloadedSong(next)) return;
    final videoId = next['videoId']?.toString() ?? '';
    if (videoId.isEmpty || _latePrefetchVideoId == videoId) return;
    _latePrefetchVideoId = videoId;
    _prefetchNextInQueue(retry: true);
  }
}
