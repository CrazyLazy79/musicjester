import 'package:audio_service/audio_service.dart';

/// What to play when Android Auto sends a media ID from the browse tree.
class AutoPlayTarget {
  final List<Map<String, dynamic>> songs;
  final int index;

  const AutoPlayTarget(this.songs, this.index);
}

/// Builds the Android Auto browse tree from the Music Jester library.
///
/// The root holds three folders: Favourites, Playlists and Downloads.
/// Playable song items store their list and position in [targetFor].
class AndroidAutoBrowse {
  static const String favouritesId = 'auto_favourites';
  static const String playlistsId = 'auto_playlists';
  static const String downloadsId = 'auto_downloads';
  static const String playlistPrefix = 'auto_playlist:';
  static const String defaultRootId = 'root';

  final Map<String, AutoPlayTarget> _targets = {};

  AutoPlayTarget? targetFor(String mediaId) => _targets[mediaId];

  List<MediaItem> children({
    required String parentMediaId,
    required List favourites,
    required List downloads,
    required Map<String, Map> playlists,
    String rootId = defaultRootId,
  }) {
    if (parentMediaId == rootId) {
      return const [
        MediaItem(id: favouritesId, title: 'Favourites', playable: false),
        MediaItem(id: playlistsId, title: 'Playlists', playable: false),
        MediaItem(id: downloadsId, title: 'Downloads', playable: false),
      ];
    }
    if (parentMediaId == favouritesId) {
      return _songItems('auto_fav_', _maps(favourites));
    }
    if (parentMediaId == downloadsId) {
      return _songItems('auto_dl_', _maps(downloads));
    }
    if (parentMediaId == playlistsId) {
      final items = <MediaItem>[];
      for (final entry in playlists.entries) {
        final playlist = entry.value;
        items.add(
          MediaItem(
            id: '$playlistPrefix${entry.key}',
            title: playlist['title']?.toString() ?? 'Playlist',
            playable: false,
          ),
        );
      }
      return items;
    }
    if (parentMediaId.startsWith(playlistPrefix)) {
      final key = parentMediaId.substring(playlistPrefix.length);
      final playlist = playlists[key];
      if (playlist == null) return const [];
      final songs = playlist['songs'];
      if (songs is! List) return const [];
      return _songItems('auto_pl_${key}_', _maps(songs));
    }
    return const [];
  }

  /// Finds downloaded songs that match [query] for offline Android Auto search.
  ///
  /// All words in the query must appear in the title, artist, album or
  /// subtitle. Title matches come first. The original order is kept for ties.
  List<Map<String, dynamic>> searchSongs(
    List songs,
    String query, {
    int limit = 5,
  }) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty || limit <= 0) return const [];
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final matches = <({int index, int score, Map<String, dynamic> song})>[];
    final candidates = _maps(songs);
    for (var i = 0; i < candidates.length; i++) {
      final song = candidates[i];
      final title = (song['title']?.toString() ?? '').toLowerCase();
      final searchable = [
        title,
        _artist(song) ?? '',
        _album(song) ?? '',
        song['subtitle']?.toString() ?? '',
      ].join(' ').toLowerCase();
      if (!words.every(searchable.contains)) continue;
      var score = 0;
      if (title == text) {
        score = 100;
      } else if (title.startsWith(text)) {
        score = 80;
      } else if (title.contains(text)) {
        score = 60;
      } else if (searchable.contains(text)) {
        score = 40;
      } else {
        score = 10;
      }
      score += words.where(title.contains).length * 5;
      matches.add((index: i, score: score, song: song));
    }
    matches.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });
    return matches.take(limit).map((match) => match.song).toList();
  }

  List<MediaItem> _songItems(String prefix, List<Map<String, dynamic>> songs) {
    final items = <MediaItem>[];
    for (var i = 0; i < songs.length; i++) {
      final song = songs[i];
      final id = '$prefix$i';
      _targets[id] = AutoPlayTarget(songs, i);
      items.add(
        MediaItem(
          id: id,
          title: song['title']?.toString() ?? 'Unknown title',
          artist: _artist(song),
          album: _album(song),
          artUri: _artUri(song),
        ),
      );
    }
    return items;
  }

  List<Map<String, dynamic>> _maps(List items) {
    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String? _artist(Map<String, dynamic> song) {
    final artists = song['artists'];
    if (artists is List) {
      final names = artists
          .map((artist) => artist is Map ? artist['name'] : artist)
          .where((name) => name != null && name.toString().trim().isNotEmpty)
          .join(', ');
      if (names.isNotEmpty) return names;
    }
    for (final key in ['artist', 'artistName', 'subtitle']) {
      final value = song[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return null;
  }

  String? _album(Map<String, dynamic> song) {
    final album = song['album'];
    if (album is Map && album['name'] != null) return album['name'].toString();
    final name = song['albumName'];
    if (name != null && name.toString().trim().isNotEmpty) {
      return name.toString();
    }
    return null;
  }

  Uri? _artUri(Map<String, dynamic> song) {
    final thumbnails = song['thumbnails'];
    if (thumbnails is List && thumbnails.isNotEmpty) {
      final first = thumbnails.first;
      final url = first is Map ? first['url'] : first;
      if (url != null && url.toString().isNotEmpty) {
        return Uri.tryParse(url.toString());
      }
    }
    final thumbnail = song['thumbnail'];
    if (thumbnail != null && thumbnail.toString().isNotEmpty) {
      return Uri.tryParse(thumbnail.toString());
    }
    return null;
  }
}
