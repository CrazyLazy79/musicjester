import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playlist_import_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic() : super(
    config: YTConfig(
      visitorData: 'v',
      language: 'en',
      location: 'US',
      apiKey: 'k',
      clientName: 'WEB_REMIX',
      clientVersion: '1',
    ),
  );

  final List<String> queries = [];

  @override
  Future<Map<String, dynamic>> search(
    String query, {
    String? filter,
    String? scope,
    int limit = 30,
    bool ignoreSpelling = false,
    String additionalParams = '',
    Map<String, dynamic>? endpoint,
  }) async {
    queries.add(query);
    if (query.contains('Unknown')) return {'sections': []};
    return {
      'sections': [
        {
          'contents': [
            {'title': 'Song for $query', 'videoId': 'vid-${queries.length}'},
          ],
        },
      ],
    };
  }
}

String _spotifyHtml(String name, List<Map<String, String>> tracks) {
  final data = {
    'props': {
      'pageProps': {
        'state': {
          'data': {
            'entity': {'name': name, 'trackList': tracks},
          },
        },
      },
    },
  };
  return '<html><script id="__NEXT_DATA__" type="application/json">'
      '${jsonEncode(data)}</script></html>';
}

void main() {
  test('reads playlist IDs from Spotify links and URIs', () {
    expect(spotifyPlaylistId('https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M?si=abc'),
        '37i9dQZF1DXcBWIGoYBM5M');
    expect(spotifyPlaylistId('https://open.spotify.com/intl-de/playlist/abc123'),
        'abc123');
    expect(spotifyPlaylistId('https://open.spotify.com/embed/playlist/xyz789'),
        'xyz789');
    expect(spotifyPlaylistId('spotify:playlist:37i9dQZF1DXcBWIGoYBM5M'),
        '37i9dQZF1DXcBWIGoYBM5M');
    expect(spotifyPlaylistId('https://music.youtube.com/playlist?list=PL123'), isNull);
    expect(spotifyPlaylistId('not a link'), isNull);
  });

  test('reads the name and tracks from a Spotify embed page', () {
    final playlist = parseSpotifyEmbed(_spotifyHtml('My Mix', [
      {'title': 'Song One', 'subtitle': 'Artist A\u00a0, Artist B'},
      {'title': 'Song One', 'subtitle': 'Artist A , Artist B'},
      {'title': 'Song Two', 'subtitle': 'Artist C'},
      {'title': ''},
    ]));
    expect(playlist.title, 'My Mix');
    expect(playlist.tracks.length, 2);
    expect(playlist.tracks.first.query, 'Song One Artist A , Artist B');
    expect(playlist.tracks.last.query, 'Song Two Artist C');
  });

  test('rejects a Spotify page without playlist data', () {
    expect(
      () => parseSpotifyEmbed('<html>Nothing here</html>'),
      throwsA(isA<PlaylistImportException>()),
    );
  });

  test('imports a Spotify playlist and reports missing songs', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(),
          'https://open.spotify.com/embed/playlist/abc123');
      return http.Response(
        _spotifyHtml('Road Trip', [
          {'title': 'Song One', 'subtitle': 'Artist A'},
          {'title': 'Song Two', 'subtitle': 'Artist B'},
        ]),
        200,
      );
    });
    final service = PlaylistImportService(client: client);
    final ytMusic = _FakeYTMusic();
    String? createdTitle;
    List<Map<String, dynamic>>? createdSongs;
    var lastDone = 0;

    final result = await service.importSpotifyPlaylist(
      link: 'https://open.spotify.com/playlist/abc123?si=share',
      ytMusic: ytMusic,
      onProgress: (done, total) => lastDone = done,
      maxConcurrentSearches: 1,
      createPlaylist: (title, songs) async {
        createdTitle = title;
        createdSongs = songs;
        return 'CSTMPL1';
      },
    );

    expect(lastDone, 2);
    expect(ytMusic.queries,
        containsAll(['Song One Artist A', 'Song Two Artist B']));
    expect(createdTitle, 'Road Trip');
    expect(createdSongs!.length, 2);
    expect(createdSongs!.first['subtitle'], 'Artist A');
    expect(createdSongs!.last['subtitle'], 'Artist B');
    expect(result.playlistKey, 'CSTMPL1');
    expect(result.matched, 2);
    expect(result.missing, isEmpty);
    expect(result.message, 'Imported 2 of 2 songs to "Road Trip".');
  });

  test('fails with a clear message when no songs match', () async {
    final client = MockClient((request) async => http.Response(
        _spotifyHtml('Empty Mix', [
          {'title': 'Unknown Song', 'subtitle': 'Nobody'},
        ]),
        200));
    final service = PlaylistImportService(client: client);
    await expectLater(
      service.importSpotifyPlaylist(
        link: 'https://open.spotify.com/playlist/abc123',
        ytMusic: _FakeYTMusic(),
        createPlaylist: (title, songs) async => 'CSTMPL1',
        maxConcurrentSearches: 1,
      ),
      throwsA(isA<PlaylistImportException>()),
    );
  });
}
