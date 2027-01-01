import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/lastfm_queue.dart';
import 'package:gyawun/services/lastfm_service.dart';
import 'package:http/http.dart' as http;

void main() {
  group('Last.fm pending scrobbles', () {
    test('keeps entries when sending stops on a network error', () async {
      final saved = <List<Map<String, dynamic>>>[];
      final queue = LastFmQueue(
        persist: (entries) async {
          saved.add(entries.map(Map<String, dynamic>.from).toList());
        },
      );
      await queue.add(
        artist: 'Cher',
        title: 'Believe',
        album: 'Believe',
        durationSeconds: 239,
        playedAt: DateTime.utc(2023, 11, 14, 22, 13, 20),
      );
      await queue.add(artist: 'Artist', title: 'Track');

      var calls = 0;
      final sent = await queue.flush((entry) async {
        calls++;
        return false; // Network still down.
      });
      expect(calls, 1);
      expect(sent, 0);
      expect(queue.length, 2);
      expect(saved.length, 2);

      final retried = await queue.flush((entry) async => true);
      expect(retried, 2);
      expect(queue.isEmpty, true);
      expect(saved.last, isEmpty);
    });

    test('caps the queue and clears it', () async {
      final queue = LastFmQueue(persist: (_) async {});
      for (var i = 0; i < LastFmQueue.maxEntries + 5; i++) {
        await queue.add(artist: 'A', title: 'T$i');
      }
      expect(queue.length, LastFmQueue.maxEntries);
      expect(queue.entries.first['title'], 'T5');
      await queue.clear();
      expect(queue.isEmpty, true);
    });

    test('keeps a new scrobble added while sending', () async {
      final saved = <List<Map<String, dynamic>>>[];
      final queue = LastFmQueue(
        persist: (entries) async {
          saved.add(entries.map(Map<String, dynamic>.from).toList());
        },
      );
      await queue.add(artist: 'Artist', title: 'First');
      final gate = Completer<void>();
      var calls = 0;
      final flushing = queue.flush((entry) async {
        calls++;
        if (calls == 1) {
          await gate.future;
          return true;
        }
        return false;
      });
      await queue.add(artist: 'Artist', title: 'Second');
      gate.complete();
      expect(await flushing, 1);
      expect(queue.entries.map((entry) => entry['title']), ['Second']);
      expect(saved.last.map((entry) => entry['title']), ['Second']);
    });

    test('skips duplicate timestamps and removes the oldest entry', () async {
      final queue = LastFmQueue(persist: (_) async {});
      final playedAt = DateTime.utc(2023, 11, 14, 22, 13, 20);
      await queue.add(artist: 'A', title: 'First', playedAt: playedAt);
      await queue.add(artist: 'A', title: 'First', playedAt: playedAt);
      await queue.add(
        artist: 'A',
        title: 'Second',
        playedAt: playedAt.add(const Duration(minutes: 4)),
      );
      expect(queue.length, 2);
      expect(queue.oldestTimestamp, 1700000000);
      expect(await queue.removeOldest(), true);
      expect(queue.length, 1);
      expect(queue.entries.first['title'], 'Second');
      expect(await queue.removeOldest(), true);
      expect(await queue.removeOldest(), false);
    });

    test('builds request params from saved entries', () {
      final params = LastFmService.pendingEntryParams({
        'artist': 'Cher',
        'title': 'Believe',
        'album': 'Believe',
        'duration': 239,
        'timestamp': 1700000000,
      }, 'session-key');
      expect(params, isNotNull);
      expect(params!['method'], 'track.scrobble');
      expect(params['timestamp'], '1700000000');
      expect(params['sk'], 'session-key');
      expect(params['duration'], '239');
      expect(params['album'], 'Believe');

      expect(
        LastFmService.pendingEntryParams({'title': 'No artist'}, 'key'),
        isNull,
      );
      expect(
        LastFmService.pendingEntryParams({
          'artist': 'A',
          'title': 'B',
          'timestamp': 'bad',
        }, 'key'),
        isNull,
      );
      final sparse = LastFmService.pendingEntryParams({
        'artist': 'A',
        'title': 'B',
        'timestamp': 1,
        'album': '',
        'duration': 0,
      }, 'key');
      expect(sparse!.containsKey('album'), false);
      expect(sparse.containsKey('duration'), false);
    });

    test(
      'keeps a scrobble when Last.fm returns HTTP 200 temporary error',
      () async {
        final queue = LastFmQueue(persist: (_) async {});
        await queue.add(artist: 'Artist', title: 'Track');

        final sent = await queue.flush((entry) async {
          try {
            LastFmService.decodeLastFmResponse(
              200,
              jsonEncode({'error': 16, 'message': 'Temporary error'}),
            );
            return true;
          } catch (error) {
            return !LastFmService.isRetryableError(error);
          }
        });

        expect(sent, 0);
        expect(queue.length, 1);
        expect(queue.entries.single['title'], 'Track');
      },
    );

    test('detects retryable Last.fm errors', () {
      expect(LastFmService.isRetryableError(TimeoutException('slow')), true);
      expect(
        LastFmService.isRetryableError(const SocketException('offline')),
        true,
      );
      expect(
        LastFmService.isRetryableError(http.ClientException('down')),
        true,
      );
      expect(
        LastFmService.isRetryableError(
          Exception('Last.fm request failed (503)'),
        ),
        true,
      );
      expect(
        LastFmService.isRetryableError(Exception('Invalid session key')),
        false,
      );
    });
  });
}
