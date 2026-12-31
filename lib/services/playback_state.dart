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
    'songs': songs.map(songForStorage).toList(),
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
      songs.add(songForStorage(song));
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

const Set<String> _remoteSecretQueryKeys = {
  'u',
  't',
  's',
  'api_key',
  'apiKey',
  'X-Emby-Token',
};

/// Removes login values from a remote URL query string.
String stripRemoteAuthFromUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasQuery) return url;
  final query = Map<String, String>.from(uri.queryParameters);
  final before = query.length;
  query.removeWhere((key, _) => _remoteSecretQueryKeys.contains(key));
  if (query.length == before) return url;
  return uri.replace(queryParameters: query).toString();
}

/// Removes server logins and stream URLs before a song is saved to disk.
/// The player rebuilds the stream URL and cover login when it loads the song.
Map<String, dynamic> songForStorage(Map<String, dynamic> song) {
  final copy = Map<String, dynamic>.from(song);
  if (songSourceOf(copy) != SongSource.remote) return copy;
  copy.remove('streamUrl');
  final thumbnails = copy['thumbnails'];
  if (thumbnails is List) {
    copy['thumbnails'] = thumbnails.map((thumbnail) {
      if (thumbnail is! Map) return thumbnail;
      final item = Map<String, dynamic>.from(thumbnail);
      final url = item['url'];
      if (url is String && url.isNotEmpty) {
        item['url'] = stripRemoteAuthFromUrl(url);
      }
      return item;
    }).toList();
  }
  return copy;
}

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
