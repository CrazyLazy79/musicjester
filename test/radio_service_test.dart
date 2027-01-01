import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/radio_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TrackingClient extends http.BaseClient {
  bool closed = false;
  int closeCalls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw UnimplementedError();
  }

  @override
  void close() {
    closeCalls++;
    closed = true;
    super.close();
  }
}

void main() {
  Map<String, dynamic> stationJson({
    String uuid = 'abc-123',
    String name = 'Jazz FM',
    String url = 'https://stream.example.com/jazz',
    String urlResolved = '',
    String favicon = 'https://example.com/icon.png',
    String homepage = 'https://example.com',
    String country = 'Germany',
    String language = 'german,english',
    String tags = 'jazz, smooth jazz, ,lounge',
    String codec = 'MP3',
    int bitrate = 128,
  }) {
    return {
      'stationuuid': uuid,
      'name': name,
      'url': url,
      'url_resolved': urlResolved,
      'favicon': favicon,
      'country': country,
      'language': language,
      'tags': tags,
      'codec': codec,
      'bitrate': bitrate,
      'clickcount': 42,
      'homepage': homepage,
    };
  }

  group('Radio Browser station parsing', () {
    test('reads station fields and prefers the resolved stream URL', () {
      final stations = RadioService.parseStations([
        stationJson(urlResolved: 'https://resolved.example.com/jazz'),
      ]);
      expect(stations.length, 1);
      final station = stations.first;
      expect(station.uuid, 'abc-123');
      expect(station.name, 'Jazz FM');
      expect(station.url, 'https://resolved.example.com/jazz');
      expect(station.country, 'Germany');
      expect(station.language, 'german,english');
      expect(station.tags, ['jazz', 'smooth jazz', 'lounge']);
      expect(station.codec, 'MP3');
      expect(station.bitrate, 128);
      expect(station.clickCount, 42);
      expect(station.favicon, 'https://example.com/icon.png');
    });

    test('uses the plain URL when the resolved URL is empty', () {
      final stations = RadioService.parseStations([stationJson()]);
      expect(stations.single.url, 'https://stream.example.com/jazz');
    });

    test('skips entries without a name, id or stream URL', () {
      final stations = RadioService.parseStations([
        stationJson(uuid: ''),
        stationJson(name: '  '),
        stationJson(url: '', urlResolved: ''),
        'not a map',
        stationJson(uuid: 'good', name: 'Good One'),
      ]);
      expect(stations.map((station) => station.uuid), ['good']);
    });

    test('accepts https URLs and local http URLs only', () {
      final stations = RadioService.parseStations([
        stationJson(uuid: 'file-url', url: 'file:///etc/passwd'),
        stationJson(uuid: 'script-url', url: 'javascript:alert(1)'),
        stationJson(
          uuid: 'remote-http',
          url: 'http://plain.example.com/live',
          urlResolved: 'ftp://bad.example.com/live',
        ),
        stationJson(
          uuid: 'https-fallback',
          url: 'https://secure.example.com/live',
          urlResolved: 'http://plain.example.com/live',
        ),
        stationJson(uuid: 'local-http', url: 'http://192.168.1.5:8000/live'),
        stationJson(uuid: 'https-url', url: 'https://secure.example.com/live'),
      ]);
      expect(stations.map((station) => station.uuid), [
        'https-fallback',
        'local-http',
        'https-url',
      ]);
      expect(stations[0].url, 'https://secure.example.com/live');
      expect(stations[1].url, 'http://192.168.1.5:8000/live');
      expect(stations.last.url, 'https://secure.example.com/live');
    });

    test('rejects an answer that is not a list', () {
      expect(
        () => RadioService.parseStations({'error': 'nope'}),
        throwsA(isA<RadioException>()),
      );
      expect(
        () => RadioService.parseOptions('nope'),
        throwsA(isA<RadioException>()),
      );
    });

    test('turns a station into a radio song for the player', () {
      final station = RadioService.parseStations([stationJson()]).single;
      final song = station.toSong();
      expect(song['videoId'], 'radio:abc-123');
      expect(song['radio'], true);
      expect(song['radioUuid'], 'abc-123');
      expect(song['streamUrl'], 'https://stream.example.com/jazz');
      expect(song['title'], 'Jazz FM');
      expect(song['subtitle'], 'Germany • jazz, smooth jazz, lounge');
      expect(song['thumbnails'], [
        {'url': 'https://example.com/icon.png'},
      ]);
    });

    test('omits thumbnails when a station has no favicon', () {
      final station = RadioService.parseStations([
        stationJson(favicon: ''),
      ]).single;
      final song = station.toSong();
      expect(song.containsKey('thumbnails'), false);
      expect(song['subtitle'], 'Germany • jazz, smooth jazz, lounge');
    });

    test('clears homepage and favicon values that are not http URLs', () {
      final station = RadioService.parseStations([
        stationJson(
          homepage: 'javascript:alert(1)',
          favicon: 'file:///etc/passwd',
        ),
      ]).single;
      expect(station.homepage, '');
      expect(station.favicon, '');
      expect(station.toSong().containsKey('thumbnails'), false);
    });

    test('drops a public http favicon and keeps a local http favicon', () {
      final publicStation = RadioService.parseStations([
        stationJson(
          homepage: 'http://plain.example.com',
          favicon: 'http://plain.example.com/icon.png',
        ),
      ]).single;
      expect(publicStation.homepage, '');
      expect(publicStation.favicon, '');
      expect(publicStation.toSong().containsKey('thumbnails'), false);

      final localStation = RadioService.parseStations([
        stationJson(
          homepage: 'http://192.168.1.5',
          favicon: 'http://192.168.1.5/icon.png',
        ),
      ]).single;
      expect(localStation.homepage, 'http://192.168.1.5');
      expect(localStation.favicon, 'http://192.168.1.5/icon.png');
      expect(localStation.toSong()['thumbnails'], [
        {'url': 'http://192.168.1.5/icon.png'},
      ]);
    });
  });

  group('Radio Browser filter options', () {
    test('sorts options by station count and drops empty ones', () {
      final options = RadioService.parseOptions([
        {'name': 'jazz', 'stationcount': 120},
        {'name': 'pop', 'stationcount': 500},
        {'name': '', 'stationcount': 40},
        {'name': 'oldies', 'stationcount': 0},
      ]);
      expect(options.map((option) => option.name), ['pop', 'jazz']);
      expect(options.first.stationCount, 500);
    });
  });

  group('Radio Browser requests', () {
    test('dispose closes the HTTP client once', () {
      final client = _TrackingClient();
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: client,
      );
      service.dispose();
      service.dispose();
      expect(client.closed, true);
      expect(client.closeCalls, 1);
    });

    test('sends the chosen country, genre and language filters', () async {
      late Uri requestedUri;
      late Map<String, String> requestedHeaders;
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async {
          requestedUri = request.url;
          requestedHeaders = request.headers;
          return http.Response(
            jsonEncode([stationJson()]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final stations = await service.searchStations(
        country: 'Germany',
        genre: 'jazz',
        language: 'german',
      );

      expect(stations.length, 1);
      expect(requestedUri.path, '/json/stations/search');
      expect(requestedUri.queryParameters['country'], 'Germany');
      expect(requestedUri.queryParameters['tag'], 'jazz');
      expect(requestedUri.queryParameters['language'], 'german');
      expect(requestedUri.queryParameters['hidebroken'], 'true');
      expect(requestedUri.queryParameters['order'], 'clickcount');
      expect(requestedUri.queryParameters['reverse'], 'true');
      expect(requestedHeaders['User-Agent'], contains('MusicJester'));
    });

    test('leaves out filters that are not set', () async {
      late Uri requestedUri;
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async {
          requestedUri = request.url;
          return http.Response('[]', 200);
        }),
      );
      await service.searchStations();
      expect(requestedUri.queryParameters.containsKey('country'), false);
      expect(requestedUri.queryParameters.containsKey('tag'), false);
      expect(requestedUri.queryParameters.containsKey('language'), false);
    });

    test('reads countries, genres and languages', () async {
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async {
          expect(request.url.queryParameters['order'], 'stationcount');
          expect(request.url.queryParameters['reverse'], 'true');
          switch (request.url.path) {
            case '/json/countries':
              return http.Response(
                jsonEncode([
                  {'name': 'Austria', 'stationcount': 10},
                  {'name': 'Germany', 'stationcount': 90},
                ]),
                200,
              );
            case '/json/tags':
              return http.Response(
                jsonEncode([
                  {'name': 'rock', 'stationcount': 5},
                  {'name': 'pop', 'stationcount': 50},
                ]),
                200,
              );
            case '/json/languages':
              return http.Response(
                jsonEncode([
                  {'name': 'german', 'stationcount': 70},
                  {'name': 'english', 'stationcount': 200},
                ]),
                200,
              );
          }
          return http.Response('not found', 404);
        }),
      );

      final countries = await service.fetchCountries();
      final genres = await service.fetchGenres();
      final languages = await service.fetchLanguages();
      expect(countries.map((option) => option.name), ['Germany', 'Austria']);
      expect(genres.map((option) => option.name), ['pop', 'rock']);
      expect(languages.map((option) => option.name), ['english', 'german']);
    });

    test('reports an error when the directory fails', () async {
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async => http.Response('oops', 503)),
      );
      await expectLater(
        service.searchStations(),
        throwsA(
          predicate(
            (error) => error is RadioException && error.message.contains('503'),
            'radio error with status code',
          ),
        ),
      );
    });

    test('reports an error when the directory sends no JSON', () async {
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async => http.Response('<html>', 200)),
      );
      await expectLater(
        service.searchStations(),
        throwsA(isA<RadioException>()),
      );
    });

    test('counts a station click and ignores failures', () async {
      final requested = <String>[];
      final service = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async {
          requested.add(request.url.path);
          return http.Response('', 200);
        }),
      );
      await service.registerClick('abc 123');
      expect(requested, ['/json/url/abc%20123']);

      final failing = RadioService(
        baseUrl: 'https://radio.test',
        client: MockClient((request) async => throw Exception('offline')),
      );
      await failing.registerClick('abc-123');
    });
  });
}
