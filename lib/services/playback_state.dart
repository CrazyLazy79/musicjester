import '../utils/song_source.dart';

/// Saved queue and position for "continue playback" after a restart.
class SavedPlayback {
  final List<Map<String, dynamic>> songs;
  final int index;
  final int positionMs;

  const SavedPlayback({
    required this.songs,
    required this.index,
    required this.positionMs,
  });

  String get queueKey => keyForSongs(songs);

  String get title {
    final song = songs[index.clamp(0, songs.length - 1)];
    return song['title']?.toString() ?? 'Saved queue';
  }

  /// The saved queue to restore on app start. The newest queue is first.
  static SavedPlayback? latestToRestore(Iterable<SavedPlayback> sessions) =>
      sessions.isEmpty ? null : sessions.first;

  static String keyForSongs(List<Map<String, dynamic>> songs) {
    if (songs.isEmpty) return '';
    final first = songs.first['videoId'];
    final last = songs.last['videoId'];
    return '$first|$last|${songs.length}';
  }

  Map<String, dynamic> toMap() => {
    'songs': songs,
    'index': index,
    'positionMs': positionMs,
  };

  static SavedPlayback? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final rawSongs = raw['songs'];
    if (rawSongs is! List || rawSongs.isEmpty) return null;
    final songs = <Map<String, dynamic>>[];
    for (final item in rawSongs) {
      if (item is! Map) return null;
      final song = Map<String, dynamic>.from(item);
      final videoId = song['videoId'];
      final title = song['title'];
      if (videoId is! String || videoId.isEmpty) return null;
      if (title is! String || title.isEmpty) return null;
      songs.add(song);
    }
    final rawIndex = raw['index'];
    final index = rawIndex is num ? rawIndex.toInt() : 0;
    final rawPosition = raw['positionMs'];
    final position = rawPosition is num ? rawPosition.toInt() : 0;
    return SavedPlayback(
      songs: songs,
      index: index.clamp(0, songs.length - 1),
      positionMs: position < 0 ? 0 : position,
    );
  }
}

/// Finds the restored queue position for [savedIndex] when some songs were
/// skipped. Uses the same song when present, otherwise the nearest earlier
/// song.
int restoredQueueIndex(List<int> originalIndices, int savedIndex) {
  if (originalIndices.isEmpty) return 0;
  final exact = originalIndices.indexOf(savedIndex);
  if (exact >= 0) return exact;
  var index = 0;
  for (var i = 0; i < originalIndices.length; i++) {
    if (originalIndices[i] <= savedIndex) index = i;
  }
  return index;
}

/// True when every song in [songs] can be saved for later.
bool canSavePlaybackQueue(Iterable<Map<String, dynamic>> songs) =>
    songs.isNotEmpty &&
    songs.every((song) => songSourceOf(song).savesPlaybackQueue);

/// History is not added when a saved queue is restored on app launch.
bool shouldAddPlaybackHistory(
  SongSource source, {
  required bool restoringSavedQueue,
}) => !restoringSavedQueue && source.savesHistory;

/// Picks the downloaded file when downloads are preferred or offline.
bool shouldUseDownloadedCopy({
  required bool isDownloaded,
  required bool playDownloadsFirst,
  required bool offline,
}) {
  return isDownloaded && (playDownloadsFirst || offline);
}
