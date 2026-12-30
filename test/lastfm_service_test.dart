import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/lastfm_service.dart';

void main() {
  group('Last.fm request signing', () {
    test('sorts parameters and ignores format and api_sig', () {
      final signature = LastFmService.signParams({
        'method': 'track.scrobble',
        'artist': 'Cher',
        'track': 'Believe',
        'timestamp': '1700000000',
        'api_key': 'test-api-key',
        'format': 'json',
        'api_sig': 'old-signature',
      }, 'test-secret');

      expect(signature, '53cd041a157e702246a503ee322ba0c4');
    });

    test('builds a signed request with format outside the signature', () {
      final request = LastFmService.buildRequest(
        params: {
          'method': 'track.scrobble',
          'artist': 'Cher',
          'track': 'Believe',
          'timestamp': '1700000000',
          'sk': 'test-session',
        },
        apiKey: 'test-api-key',
        apiSecret: 'test-secret',
      );

      expect(request['method'], 'track.scrobble');
      expect(request['api_key'], 'test-api-key');
      expect(request['sk'], 'test-session');
      expect(request['format'], 'json');
      expect(request['api_sig'], 'e6991884519d45f2cb8e26ec45467fcc');

      final unsigned = Map<String, String>.from(request)
        ..remove('format')
        ..remove('api_sig');
      expect(
        LastFmService.signParams(unsigned, 'test-secret'),
        request['api_sig'],
      );
    });
  });

  group('Last.fm scrobble timing', () {
    test('waits for half of a normal track', () {
      expect(
        LastFmService.shouldScrobble(
          positionSeconds: 149,
          durationSeconds: 300,
        ),
        false,
      );
      expect(
        LastFmService.shouldScrobble(
          positionSeconds: 150,
          durationSeconds: 300,
        ),
        true,
      );
    });

    test('caps the wait at four minutes', () {
      expect(
        LastFmService.shouldScrobble(
          positionSeconds: 239,
          durationSeconds: 600,
        ),
        false,
      );
      expect(
        LastFmService.shouldScrobble(
          positionSeconds: 240,
          durationSeconds: 600,
        ),
        true,
      );
    });

    test('ignores tracks of 30 seconds or less', () {
      expect(
        LastFmService.shouldScrobble(positionSeconds: 30, durationSeconds: 30),
        false,
      );
    });

    test('waits four minutes when the duration is unknown', () {
      expect(LastFmService.shouldScrobble(positionSeconds: 239), false);
      expect(LastFmService.shouldScrobble(positionSeconds: 240), true);
    });

    test('treats zero duration as unknown', () {
      expect(
        LastFmService.shouldScrobble(positionSeconds: 239, durationSeconds: 0),
        false,
      );
      expect(
        LastFmService.shouldScrobble(positionSeconds: 240, durationSeconds: 0),
        true,
      );
    });
  });

  group('Last.fm scrobble payload', () {
    test('includes optional album and duration when present', () {
      final params = LastFmService.scrobbleParams(
        artist: 'Cher',
        title: 'Believe',
        album: 'Believe',
        durationSeconds: 239,
        sessionKey: 'test-session',
        playedAt: DateTime.utc(2023, 11, 14, 22, 13, 20),
      );

      expect(params, {
        'method': 'track.scrobble',
        'artist': 'Cher',
        'track': 'Believe',
        'timestamp': '1700000000',
        'sk': 'test-session',
        'album': 'Believe',
        'duration': '239',
      });
    });

    test('omits empty album and non-positive duration', () {
      final params = LastFmService.scrobbleParams(
        artist: 'Cher',
        title: 'Believe',
        album: '',
        durationSeconds: 0,
        sessionKey: 'test-session',
        playedAt: DateTime.utc(2023, 11, 14, 22, 13, 20),
      );

      expect(params.containsKey('album'), false);
      expect(params.containsKey('duration'), false);
    });
  });
}
