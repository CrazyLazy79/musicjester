/// A song map with lowercase title and searchable text kept in memory.
class _IndexedSong {
  final Map<String, dynamic> song;
  final String title;
  final String searchable;

  const _IndexedSong({
    required this.song,
    required this.title,
    required this.searchable,
  });

  factory _IndexedSong.fromMap(Map song) {
    final copy = Map<String, dynamic>.from(song);
    final title = (copy['title']?.toString() ?? '').toLowerCase();
    final searchable = [
      title,
      _artistsText(copy),
      _albumText(copy),
      copy['artist']?.toString() ?? '',
      copy['artistName']?.toString() ?? '',
      copy['albumName']?.toString() ?? '',
      copy['subtitle']?.toString() ?? '',
    ].join(' ').toLowerCase();
    return _IndexedSong(song: copy, title: title, searchable: searchable);
  }
}

/// Finds songs whose title, artist, album or subtitle contains every word
/// of [query]. Title matches come first. A blank query returns no songs.
List<Map<String, dynamic>> filterSongsByQuery(
  List songs,
  String query, {
  int limit = 25,
}) {
  final entries = songs
      .whereType<Map>()
      .map(_IndexedSong.fromMap)
      .toList(growable: false);
  return _searchEntries(entries, query, limit);
}

List<Map<String, dynamic>> _searchEntries(
  List<_IndexedSong> entries,
  String query,
  int limit,
) {
  final text = query.trim().toLowerCase();
  if (text.isEmpty || limit <= 0) return [];
  final words = text
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  final matches = <({int index, int score, _IndexedSong entry})>[];
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    if (!words.every(entry.searchable.contains)) continue;
    final title = entry.title;
    var score = 0;
    if (title == text) {
      score = 100;
    } else if (title.startsWith(text)) {
      score = 80;
    } else if (title.contains(text)) {
      score = 60;
    } else if (entry.searchable.contains(text)) {
      score = 40;
    } else {
      score = 10;
    }
    score += words.where(title.contains).length * 5;
    matches.add((index: i, score: score, entry: entry));
  }
  matches.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });
  return matches
      .take(limit)
      .map((match) => Map<String, dynamic>.from(match.entry.song))
      .toList();
}

String _artistsText(Map song) {
  final artists = song['artists'];
  if (artists is List) {
    return artists
        .map((artist) => artist is Map ? artist['name'] : artist)
        .where((name) => name != null)
        .join(' ');
  }
  return '';
}

String _albumText(Map song) {
  final album = song['album'];
  if (album is Map) return album['name']?.toString() ?? '';
  return '';
}

/// Keeps a song list and its searchable text until the source changes.
///
/// Call [clear] when the library or downloads change. The next [search]
/// rebuilds the cached entries from the source.
class SongSearchIndex {
  List<_IndexedSong>? _entries;

  bool get isLoaded => _entries != null;
  bool get isEmpty => _entries?.isEmpty ?? true;

  void clear() {
    _entries = null;
  }

  void rebuild(Iterable songs) {
    _entries = songs
        .whereType<Map>()
        .map(_IndexedSong.fromMap)
        .toList(growable: false);
  }

  List<Map<String, dynamic>> search(String query, {int limit = 25}) {
    final entries = _entries;
    if (entries == null) return const [];
    return _searchEntries(entries, query, limit);
  }
}
