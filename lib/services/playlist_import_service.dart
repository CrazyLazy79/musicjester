import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:yt_music/ytmusic.dart';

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
  final List<String> missing;

  const PlaylistImportResult({
    required this.playlistKey,
    required this.title,
    required this.total,
    required this.matched,
    required this.missing,
  });

  String get message {
    final songWord = matched == 1 ? 'song' : 'songs';
    var text = 'Imported $matched of $total $songWord to "$title".';
    if (missing.isNotEmpty) {
      final missingWord = missing.length == 1 ? 'song' : 'songs';
      text += ' ${missing.length} $missingWord not found on YouTube Music.';
    }
    return text;
  }
}

/// Returns the playlist ID from a Spotify playlist link or URI, or null.
String? spotifyPlaylistId(String link) {
  final text = link.trim();
  if (text.isEmpty) return null;
  final uriMatch = RegExp(r'spotify:playlist:([A-Za-z0-9]+)').firstMatch(text);
  if (uriMatch != null) return uriMatch.group(1);
  final uri = Uri.tryParse(text);
  if (uri == null || !(uri.host == 'spotify.com' || uri.host.endsWith('.spotify.com'))) {
    return null;
  }
  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  final playlistIndex = parts.indexOf('playlist');
  if (playlistIndex == -1 || playlistIndex + 1 >= parts.length) return null;
  final id = parts[playlistIndex + 1];
  if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(id)) return null;
  return id;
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
  final Object? data;
  try {
    data = jsonDecode(match.group(1)!);
  } catch (_) {
    throw const PlaylistImportException('Could not read this Spotify playlist.');
  }
  Map? entity;
  Map? findEntity(Object? node) {
    if (node is Map) {
      if (node['trackList'] is List) return node;
      for (final value in node.values) {
        final found = findEntity(value);
        if (found != null) return found;
      }
    } else if (node is List) {
      for (final value in node) {
        final found = findEntity(value);
        if (found != null) return found;
      }
    }
    return null;
  }

  entity = findEntity(data);
  if (entity == null) {
    throw const PlaylistImportException(
      'Could not read this Spotify playlist. It may be private or empty.',
    );
  }
  final title = (entity['name'] ?? entity['title'] ?? 'Spotify Playlist')
      .toString()
      .trim();
  final tracks = <ImportedTrack>[];
  final seenTracks = <String>{};
  for (final raw in entity['trackList'] as List) {
    if (raw is! Map) continue;
    final trackTitle = raw['title']?.toString().trim() ?? '';
    if (trackTitle.isEmpty) continue;
    final subtitle = raw['subtitle']?.toString().replaceAll('\u00a0', ' ').trim() ?? '';
    final key = '$trackTitle|$subtitle'.toLowerCase();
    if (!seenTracks.add(key)) continue;
    tracks.add(ImportedTrack(title: trackTitle, artists: subtitle));
  }
  return ImportedPlaylist(
    title: title.isEmpty ? 'Spotify Playlist' : title,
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
      if (videoId.isEmpty) continue;
      return Map<String, dynamic>.from(item);
    }
  }
  return null;
}

/// Imports a public Spotify playlist by matching its songs on YouTube Music.
class PlaylistImportService {
  PlaylistImportService({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = client ?? http.Client();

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

  Future<Map<String, dynamic>?> findSong(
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
    required Future<String> Function(String title, List<Map<String, dynamic>> songs)
        createPlaylist,
    void Function(int done, int total)? onProgress,
    int maxConcurrentSearches = 3,
  }) async {
    final playlist = await fetchSpotifyPlaylist(link);
    final total = playlist.tracks.length;
    final results = List<Map<String, dynamic>?>.filled(total, null);
    final missing = <String>[];
    var next = 0;
    var done = 0;

    Future<void> worker() async {
      while (true) {
        final index = next++;
        if (index >= total) return;
        final track = playlist.tracks[index];
        try {
          results[index] = await findSong(ytMusic, track);
        } catch (_) {
          results[index] = null;
        }
        done++;
        onProgress?.call(done, total);
      }
    }

    final workers = maxConcurrentSearches.clamp(1, total);
    await Future.wait(List.generate(workers, (_) => worker()));

    final songs = <Map<String, dynamic>>[];
    final videoIds = <String>{};
    for (var i = 0; i < total; i++) {
      final song = results[i];
      final videoId = song?['videoId']?.toString() ?? '';
      if (song == null || videoId.isEmpty || !videoIds.add(videoId)) {
        missing.add(playlist.tracks[i].query);
      } else {
        songs.add(song);
      }
    }

    if (songs.isEmpty) {
      onProgress?.call(total, total);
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
      missing: missing,
    );
  }
}
