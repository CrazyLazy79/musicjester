import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playback_state.dart';

void main() {
  group('Saved playback queue', () {
    test('keeps queue order, index and position', () {
      final saved = SavedPlayback.fromMap({
        'songs': [
          {'videoId': 'a', 'title': 'First'},
          {'videoId': 'b', 'title': 'Second'},
        ],
        'index': 1,
        'positionMs': 42000,
      });

      expect(saved, isNotNull);
      expect(saved!.songs.map((song) => song['videoId']), ['a', 'b']);
      expect(saved.index, 1);
      expect(saved.positionMs, 42000);

      final roundTrip = SavedPlayback.fromMap(saved.toMap());
      expect(roundTrip!.index, 1);
      expect(roundTrip.songs.first['title'], 'First');
      expect(roundTrip.positionMs, 42000);
    });

    test('rejects broken saved queues', () {
      expect(SavedPlayback.fromMap(null), isNull);
      expect(SavedPlayback.fromMap({'songs': []}), isNull);
      expect(
        SavedPlayback.fromMap({
          'songs': [
            {'videoId': 'a'},
          ],
        }),
        isNull,
      );
      expect(
        SavedPlayback.fromMap({
          'songs': [
            {'videoId': 'a', 'title': 'A'},
            'bad',
          ],
        }),
        isNull,
      );
    });

    test('clamps index and position', () {
      final saved = SavedPlayback.fromMap({
        'songs': [
          {'videoId': 'a', 'title': 'A'},
          {'videoId': 'b', 'title': 'B'},
        ],
        'index': 9,
        'positionMs': -50,
      });
      expect(saved!.index, 1);
      expect(saved.positionMs, 0);
    });

    test('keeps update time and builds a queue key', () {
      final saved = SavedPlayback.fromMap({
        'songs': [
          {'videoId': 'a', 'title': 'A'},
          {'videoId': 'b', 'title': 'B'},
        ],
        'index': 0,
        'positionMs': 10,
      })!;
      expect(saved.queueKey, 'a|b|2');
      expect(saved.title, 'A');
    });
  });
}
