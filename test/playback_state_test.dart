import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playback_state.dart';
import 'package:gyawun/utils/song_source.dart';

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

    test('restores the newest saved queue and clamps its position', () {
      final first = SavedPlayback.fromMap({
        'songs': [
          {'videoId': 'a', 'title': 'A'},
        ],
        'index': 0,
        'positionMs': 100,
      })!;
      final second = SavedPlayback.fromMap({
        'songs': [
          {'videoId': 'b', 'title': 'B'},
        ],
        'index': 0,
        'positionMs': 200,
      })!;
      expect(SavedPlayback.latestToRestore([first, second]), same(first));
      expect(SavedPlayback.latestToRestore([]), isNull);
    });

    test('finds the restored track when some songs were skipped', () {
      expect(restoredQueueIndex([0, 1, 2], 1), 1);
      expect(restoredQueueIndex([0, 2], 1), 0);
      expect(restoredQueueIndex([0, 2], 2), 1);
      expect(restoredQueueIndex([2, 3], 1), 0);
      expect(restoredQueueIndex([], 1), 0);
    });

    test('saves local, downloaded and remote songs in a queue', () {
      final songs = [
        {'videoId': 'local:1', 'title': 'Local', 'local': true},
        {'videoId': 'yt1', 'title': 'Downloaded'},
        {'videoId': 'remote:1', 'title': 'Remote', 'remote': true},
        {'videoId': 'yt2', 'title': 'Stream'},
      ];
      expect(canSavePlaybackQueue(songs), isTrue);
      expect(songSourceOf(songs[0]).savesPlaybackQueue, isTrue);
      expect(songSourceOf(songs[1]).savesPlaybackQueue, isTrue);
      expect(songSourceOf(songs[2]).savesPlaybackQueue, isTrue);
      expect(
        canSavePlaybackQueue([
          {'videoId': 'radio:1', 'title': 'Radio', 'radio': true},
        ]),
        isFalse,
      );
      expect(canSavePlaybackQueue(const []), isFalse);
    });

    test('does not add history when it restores a saved queue', () {
      expect(
        shouldAddPlaybackHistory(SongSource.youtube, restoringSavedQueue: true),
        isFalse,
      );
      expect(
        shouldAddPlaybackHistory(
          SongSource.youtube,
          restoringSavedQueue: false,
        ),
        isTrue,
      );
      expect(
        shouldAddPlaybackHistory(SongSource.local, restoringSavedQueue: false),
        isFalse,
      );
    });
    test('uses a downloaded copy only when preferred or offline', () {
      expect(
        shouldUseDownloadedCopy(
          isDownloaded: true,
          playDownloadsFirst: true,
          offline: false,
        ),
        true,
      );
      expect(
        shouldUseDownloadedCopy(
          isDownloaded: true,
          playDownloadsFirst: false,
          offline: false,
        ),
        false,
      );
      expect(
        shouldUseDownloadedCopy(
          isDownloaded: true,
          playDownloadsFirst: false,
          offline: true,
        ),
        true,
      );
      expect(
        shouldUseDownloadedCopy(
          isDownloaded: false,
          playDownloadsFirst: true,
          offline: true,
        ),
        false,
      );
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
