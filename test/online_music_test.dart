import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/online_music_service.dart';
import 'package:gyawun/utils/music_genres.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  OnlineMusicService serviceWith(
    Object Function(Uri uri) handler,
  ) {
    return OnlineMusicService(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode(handler(request.url)),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  }

  test('genres include rock, rap and country', () {
    final labels = musicGenres.map((genre) => genre.label).toList();
    expect(labels, containsAll(['Rock', 'Rap', 'Country', 'Pop', 'Jazz']));
    expect(musicGenres.length, greaterThanOrEqualTo(12));
  });

  test('Home genres open YouTube genre pages, Oldies stays for Radio', () {
    for (final genre in homeGenres) {
      final endpoint = genre.browseEndpoint!;
      expect(endpoint['browseId'], 'FEmusic_moods_and_genres_category');
      expect(endpoint['params'], genre.browseParams);
    }
    final rock = musicGenres.firstWhere((genre) => genre.label == 'Rock');
    expect(rock.browseEndpoint!['params'], 'ggMPOg1uXzJKTm5jUEZ5Uzlu');
    expect(rock.tag, 'rock');
    expect(rock.searchQuery, 'rock');
    expect(homeGenres.any((genre) => genre.label == 'Oldies'), false);
    final oldies = musicGenres.firstWhere((genre) => genre.label == 'Oldies');
    expect(oldies.browseEndpoint, isNull);
    expect(oldies.tag, 'oldies');
    expect(oldies.ytSearchQuery, 'Oldies music');
  });

  test('searches Audius and builds a stream URL', () async {
    final service = serviceWith((uri) {
      expect(uri.host, 'api.audius.co');
      expect(uri.queryParameters['query'], 'rock');
      return {
        'data': [
          {
            'id': 'abc',
            'title': 'Body Rock',
            'duration': 176,
            'artwork': {'150x150': 'https://img.test/a.jpg'},
            'user': {'name': 'Rova'},
          },
        ],
      };
    });
    final tracks = await service.search(OnlineSource.audius, 'rock');
    expect(tracks.single.title, 'Body Rock');
    expect(tracks.single.artist, 'Rova');
    expect(tracks.single.durationSeconds, 176);
    expect(tracks.single.streamUrl, contains('/v1/tracks/abc/stream'));
    expect(tracks.single.thumbnail, 'https://img.test/a.jpg');
    final song = tracks.single.toSong();
    expect(song['remote'], true);
    expect(song['videoId'], 'online:audius:abc');
  });

  test('drops plain http artwork from public hosts', () async {
    final service = serviceWith((uri) {
      return {
        'results': [
          {
            'id': 'o1',
            'title': 'Cat rock',
            'creator': 'Nordgroove',
            'url': 'https://audio.test/cat.mp3',
            'thumbnail': 'http://img.test/cat.jpg',
          },
        ],
      };
    });
    final tracks = await service.search(OnlineSource.openverse, 'rock');
    expect(tracks.single.thumbnail, isNull);
    expect(tracks.single.toSong().containsKey('thumbnails'), false);
  });

  test('searches Openverse and lets the player open openverse links', () async {
    final service = serviceWith((uri) {
      expect(uri.host, 'api.openverse.org');
      return {
        'results': [
          {
            'id': 'o1',
            'title': 'Cat rock',
            'creator': 'Nordgroove',
            'url': 'https://audio.test/cat.mp3',
            'duration': 290000,
            'thumbnail': 'https://img.test/cat.jpg',
          },
        ],
      };
    });
    final tracks = await service.search(OnlineSource.openverse, 'rock');
    expect(tracks.single.streamUrl, 'https://audio.test/cat.mp3');
    expect(tracks.single.durationSeconds, 290);
  });

  test('searches Archive and finds the first MP3 file', () async {
    final service = serviceWith((uri) {
      if (uri.path.contains('advancedsearch')) {
        expect(uri.query, contains('collection%3Aetree'));
        return {
          'response': {
            'docs': [
              {
                'identifier': 'show1',
                'title': 'Live Show',
                'creator': ['Band'],
              },
            ],
          },
        };
      }
      expect(uri.path, '/metadata/show1');
      return {
        'files': [
          {'name': 'show1_meta.xml'},
          {'name': 'disc 1/track 01.mp3'},
        ],
      };
    });
    final tracks = await service.search(OnlineSource.archive, 'rock');
    expect(tracks.single.id, 'show1');
    expect(tracks.single.streamUrl, isNull);
    final url = await service.resolveStreamUrl(tracks.single);
    expect(url, 'https://archive.org/download/show1/disc%201/track%2001.mp3');
  });

  test('searches Deezer previews and marks them as 30s previews', () async {
    final service = serviceWith((uri) {
      expect(uri.host, 'api.deezer.com');
      return {
        'data': [
          {
            'id': 12,
            'title': 'Creep',
            'duration': 238,
            'preview': 'https://preview.test/creep.mp3',
            'artist': {'name': 'Radiohead'},
            'album': {'title': 'Pablo Honey', 'cover_small': 'https://img.test/c.jpg'},
          },
        ],
      };
    });
    final tracks = await service.search(OnlineSource.deezer, 'rock');
    expect(tracks.single.streamUrl, 'https://preview.test/creep.mp3');
    expect(OnlineSource.deezer.isPreviewOnly, true);
    expect(tracks.single.toSong()['subtitle'], contains('30 second preview'));
  });

  test('searches ccMixter and picks the MP3 file', () async {
    final service = serviceWith((uri) {
      expect(uri.host, 'ccmixter.org');
      expect(uri.queryParameters['tags'], 'rock');
      return [
        {
          'upload_id': 71623,
          'upload_name': 'Rock Loop',
          'user_name': 'Jeff',
          'files': [
            {
              'download_url': 'https://ccmixter.org/a.flac',
              'file_format_info': {'mime_type': 'audio/flac'},
            },
            {
              'download_url': 'https://ccmixter.org/a.mp3',
              'file_format_info': {'mime_type': 'audio/mpeg', 'ps': '2:33'},
            },
          ],
        },
      ];
    });
    final tracks = await service.search(OnlineSource.ccmixter, 'rock');
    expect(tracks.single.streamUrl, 'https://ccmixter.org/a.mp3');
    expect(tracks.single.durationSeconds, 153);
  });

  test('asks for a Jamendo client ID when it is not set', () async {
    final service = serviceWith((uri) => throw StateError('no request'));
    expect(service.hasJamendoKey, false);
    await expectLater(
      service.search(OnlineSource.jamendo, 'rock'),
      throwsA(
        isA<OnlineMusicException>().having(
          (e) => e.message,
          'message',
          contains('Jamendo client ID'),
        ),
      ),
    );
  });

  test('searches Jamendo with the saved client ID', () async {
    final service = OnlineMusicService(
      jamendoClientId: () => ' test-key ',
      client: MockClient((request) async {
        final uri = request.url;
        expect(uri.host, 'api.jamendo.com');
        expect(uri.path, '/v3.0/tracks/');
        expect(uri.queryParameters['client_id'], 'test-key');
        expect(uri.queryParameters['search'], 'rock');
        expect(uri.queryParameters['audioformat'], 'mp32');
        return http.Response(
          jsonEncode({
            'headers': {'status': 'success', 'code': 0},
            'results': [
              {
                'id': '77',
                'name': 'Free Rock',
                'artist_name': 'Indie Band',
                'album_name': 'Open Tape',
                'duration': 201,
                'image': 'https://img.test/j.jpg',
                'audio': 'https://audio.test/j.mp3',
              },
            ],
          }),
          200,
        );
      }),
    );
    expect(service.hasJamendoKey, true);
    final tracks = await service.search(OnlineSource.jamendo, 'rock');
    expect(tracks.single.source, OnlineSource.jamendo);
    expect(tracks.single.title, 'Free Rock');
    expect(tracks.single.artist, 'Indie Band');
    expect(tracks.single.album, 'Open Tape');
    expect(tracks.single.durationSeconds, 201);
    expect(tracks.single.streamUrl, 'https://audio.test/j.mp3');
    expect(tracks.single.toSong()['videoId'], 'online:jamendo:77');
  });
}
