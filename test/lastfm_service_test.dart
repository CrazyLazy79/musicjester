import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

  group('Last.fm API response errors', () {
    test(
      'HTTP 200 JSON temporary errors keep their code and are retryable',
      () {
        for (final code in const [11, 16, 29]) {
          expect(
            () => LastFmService.decodeLastFmResponse(
              200,
              jsonEncode({'error': code, 'message': 'Try again later'}),
            ),
            throwsA(
              isA<LastFmApiException>()
                  .having((error) => error.code, 'code', code)
                  .having(
                    (error) => LastFmService.isRetryableError(error),
                    'retryable',
                    true,
                  ),
            ),
          );
        }
      },
    );

    test('permanent HTTP 200 JSON errors are not retryable', () {
      expect(
        () => LastFmService.decodeLastFmResponse(
          200,
          jsonEncode({'error': 9, 'message': 'Invalid session key'}),
        ),
        throwsA(
          isA<LastFmApiException>().having(
            (error) => LastFmService.isRetryableError(error),
            'retryable',
            false,
          ),
        ),
      );
    });

    test('network, TLS and IO errors are retryable', () {
      expect(LastFmService.isRetryableError(HandshakeException('TLS failed')), true);
      expect(LastFmService.isRetryableError(const SocketException('closed')), true);
      expect(LastFmService.isRetryableError(TimeoutException('slow')), true);
    });

    test('keeps queued scrobbles on session errors, drops bad entries', () {
      expect(
        LastFmService.shouldRemovePendingOnError(
          const LastFmApiException(code: 9, message: 'Invalid session key'),
        ),
        false,
      );
      for (final code in const [4, 10, 13, 26]) {
        expect(
          LastFmService.shouldRemovePendingOnError(
            LastFmApiException(code: code, message: 'Session error'),
          ),
          false,
          reason: 'error $code affects the whole session',
        );
      }
      expect(
        LastFmService.shouldRemovePendingOnError(
          const LastFmApiException(code: 6, message: 'Invalid parameters'),
        ),
        true,
      );
      expect(
        LastFmService.shouldRemovePendingOnError(
          const LastFmApiException(code: 16, message: 'Temporary error'),
        ),
        false,
      );
      expect(
        LastFmService.shouldRemovePendingOnError(const LastFmHttpException(500)),
        false,
      );
      expect(
        LastFmService.shouldRemovePendingOnError(const LastFmHttpException(400)),
        false,
      );
      expect(
        LastFmService.shouldRemovePendingOnError(
          HandshakeException('TLS failed'),
        ),
        false,
      );
    });

    test('keeps new failed scrobbles unless the entry is permanently bad', () {
      for (final code in const [4, 9, 10, 13, 26]) {
        expect(
          LastFmService.shouldQueueScrobbleOnError(
            LastFmApiException(code: code, message: 'Session error'),
          ),
          true,
          reason: 'error $code affects the whole session',
        );
      }
      expect(
        LastFmService.shouldQueueScrobbleOnError(const SocketException('down')),
        true,
      );
      expect(
        LastFmService.shouldQueueScrobbleOnError(
          const LastFmHttpException(503),
        ),
        true,
      );
      expect(
        LastFmService.shouldQueueScrobbleOnError(
          const LastFmApiException(code: 6, message: 'Invalid parameters'),
        ),
        false,
      );
    });

    test('error code 8 is retryable', () {
      expect(
        LastFmService.isRetryableError(
          const LastFmApiException(code: 8, message: 'Operation failed'),
        ),
        true,
      );
    });

    test('HTTP status errors classify temporary and permanent failures', () {
      for (final code in const [408, 429, 500, 503]) {
        final error = LastFmHttpException(code);
        expect(LastFmService.isRetryableError(error), true);
      }
      for (final code in const [400, 403, 404]) {
        final error = LastFmHttpException(code);
        expect(LastFmService.isRetryableError(error), false);
      }
      expect(
        LastFmService.isRetryableError(
          Exception('Last.fm API error (16): Temporary error'),
        ),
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
