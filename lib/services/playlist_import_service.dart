import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:yt_music/ytmusic.dart';

/// Spotify links only list the first 50 songs.
const int maxSpotifyPlaylistTracks = 50;
const int _searchBatchSize = 3;

/// One song taken from an external playlist link.
class ImportedTrack {
  final String title;
  final String artists;

  const ImportedTrack({required this.title, this.artists = ''});

  String get query => artists.isEmpty ? title : '$title $artists';
}

/// A playlist read from an external link before it is matched on YouTube Music.
class ImportedPlaylist {
  final String title;
  final List<ImportedTrack> tracks;

  const ImportedPlaylist({required this.title, required this.tracks});
}

/// Raised when an imported playlist link cannot be used.
class PlaylistImportException implements Exception {
  final String message;

  const PlaylistImportException(this.message);

  @override
  String toString() => message;
}

/// Result of importing a playlist into the Music Jester library.
class PlaylistImportResult {
  final String playlistKey;
  final String title;
  final int total;
  final int matched;
  final int unmatched;

  const PlaylistImportResult({
    required this.playlistKey,
    required this.title,
    required this.total,
    required this.matched,
    required this.unmatched,
  });

  String get message {
    final songWord = matched == 1 ? 'song' : 'songs';
    var text = 'Imported $matched of $total $songWord to "$title".';
    if (unmatched > 0) {
      final missingWord = unmatched == 1 ? 'song' : 'songs';
      text += ' $unmatched $missingWord not found on YouTube Music.';
    }
    return text;
  }
}

/// Returns the playlist ID from a Spotify playlist link or URI, or null.
String? spotifyPlaylistId(String link) {
  final text = link.trim();
  if (text.isEmpty) return null;
  final uriMatch = RegExp(r'^spotify:playlist:([A-Za-z0-9]+)').firstMatch(text);
  if (uriMatch != null) return uriMatch.group(1);
  final uri = Uri.tryParse(text);
  final isSpotify =
      uri != null && (uri.host == 'spotify.com' || uri.host.endsWith('.spotify.com'));
  if (!isSpotify) return null;
  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  final index = parts.indexOf('playlist');
  if (index == -1 || index + 1 >= parts.length) return null;
  final id = parts[index + 1];
  return RegExp(r'^[A-Za-z0-9]+$').hasMatch(id) ? id : null;
}

/// Reads the playlist name and tracks from the HTML of a Spotify embed page.
ImportedPlaylist parseSpotifyEmbed(String html) {
  final match = RegExp(
    r'<script id="__NEXT_DATA__" type="application/json">(.*?)</script>',
    dotAll: true,
  ).firstMatch(html);
  if (match == null) {
    throw const PlaylistImportException(
      'Could not read this Spotify playlist. Check that the link is a public playlist link.',
    );
  }

  Object? node;
  try {
    node = jsonDecode(match.group(1)!);
  } catch (_) {
    throw const PlaylistImportException('Could not read this Spotify playlist.');
  }
  for (final key in const ['props', 'pageProps', 'state', 'data', 'entity']) {
    if (node is! Map) {
      node = null;
      break;
    }
    node = node[key];
  }
  if (node is! Map || node['trackList'] is! List) {
    throw const PlaylistImportException(
      'Could not read this Spotify playlist. It may be private or empty.',
    );
  }

  final entity = node;
  final name = entity['name']?.toString().trim() ?? '';
  final tracks = <ImportedTrack>[];
  for (final raw in (entity['trackList'] as List).take(maxSpotifyPlaylistTracks)) {
    if (raw is! Map) continue;
    final title = raw['title']?.toString().trim() ?? '';
    if (title.isEmpty) continue;
    final artists =
        raw['subtitle']?.toString().replaceAll('\u00a0', ' ').trim() ?? '';
    tracks.add(ImportedTrack(title: title, artists: artists));
  }
  return ImportedPlaylist(
    title: name.isEmpty ? 'Spotify Playlist' : name,
    tracks: tracks,
  );
}

/// Picks the first song with a video ID from a YouTube Music search result.
Map<String, dynamic>? pickSongFromSearchResult(Map<String, dynamic> feed) {
  final sections = feed['sections'];
  if (sections is! List) return null;
  for (final section in sections) {
    if (section is! Map) continue;
    final contents = section['contents'];
    if (contents is! List) continue;
    for (final item in contents) {
      if (item is! Map) continue;
      final videoId = item['videoId']?.toString() ?? '';
      if (videoId.isNotEmpty) return Map<String, dynamic>.from(item);
    }
  }
  return null;
}

/// Imports a public Spotify playlist by matching its songs on YouTube Music.
class PlaylistImportService {
  PlaylistImportService({
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<ImportedPlaylist> fetchSpotifyPlaylist(String link) async {
    final id = spotifyPlaylistId(link);
    if (id == null) {
      throw const PlaylistImportException(
        'Paste a public Spotify playlist link, for example https://open.spotify.com/playlist/...',
      );
    }
    final uri = Uri.parse('https://open.spotify.com/embed/playlist/$id');
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36',
              'Accept-Language': 'en',
            },
          )
          .timeout(timeout);
    } catch (_) {
      throw const PlaylistImportException(
        'Could not open Spotify. Check your connection and try again.',
      );
    }
    if (response.statusCode != 200) {
      throw PlaylistImportException(
        'Spotify returned an error (${response.statusCode}). Check that the playlist is public.',
      );
    }
    final playlist = parseSpotifyEmbed(response.body);
    if (playlist.tracks.isEmpty) {
      throw const PlaylistImportException(
        'This Spotify playlist is empty, or its songs cannot be read from the link.',
      );
    }
    return playlist;
  }

  Future<Map<String, dynamic>?> _findSong(
    YTMusic ytMusic,
    ImportedTrack track,
  ) async {
    final feed = await ytMusic.search(track.query, filter: 'songs', limit: 5);
    final song = pickSongFromSearchResult(feed);
    if (song != null && track.artists.isNotEmpty) {
      // The song search subtitle holds the play count. Show the artist names
      // from the imported playlist instead.
      song['subtitle'] = track.artists;
      final artists = song['artists'];
      if (artists is! List || artists.isEmpty) {
        song['artists'] = [
          {'name': track.artists},
        ];
      }
    }
    return song;
  }

  /// Reads [link], searches YouTube Music for each track and adds the matched
  /// songs to a new playlist.
  Future<PlaylistImportResult> importSpotifyPlaylist({
    required String link,
    required YTMusic ytMusic,
    required Future<String> Function(
      String title,
      List<Map<String, dynamic>> songs,
    ) createPlaylist,
    void Function(int done, int total)? onProgress,
  }) async {
    final playlist = await fetchSpotifyPlaylist(link);
    final total = playlist.tracks.length;
    final songs = <Map<String, dynamic>>[];

    for (var start = 0; start < total; start += _searchBatchSize) {
      final end = start + _searchBatchSize < total
          ? start + _searchBatchSize
          : total;
      final found = await Future.wait([
        for (var i = start; i < end; i++)
          _findSong(ytMusic, playlist.tracks[i]).catchError((_) => null),
      ]);
      for (final song in found) {
        if (song != null) songs.add(song);
      }
      onProgress?.call(end, total);
    }

    if (songs.isEmpty) {
      throw const PlaylistImportException(
        'No songs were found on YouTube Music for this playlist.',
      );
    }

    final key = await createPlaylist(playlist.title, songs);
    return PlaylistImportResult(
      playlistKey: key,
      title: playlist.title,
      total: total,
      matched: songs.length,
      unmatched: total - songs.length,
    );
  }
}
