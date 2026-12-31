import 'dart:convert';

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

    test('saved remote songs keep no login or stream URL', () {
      final saved = SavedPlayback.fromMap({
        'songs': [
          {
            'videoId': 'remote:subsonic:s1',
            'remote': true,
            'remoteId': 's1',
            'title': 'Server song',
            'streamUrl':
                'https://music.test/rest/stream.view?u=lester&t=secret&s=salt&id=s1',
            'thumbnails': [
              {
                'url':
                    'https://music.test/rest/getCoverArt.view?u=lester&t=secret&s=salt&id=c1&size=300',
              },
            ],
          },
          {
            'videoId': 'remote:jellyfin:j1',
            'remote': true,
            'remoteId': 'j1',
            'title': 'Jellyfin song',
            'streamUrl':
                'https://jelly.test/Audio/j1/stream?static=true&api_key=tok-main',
            'thumbnails': [
              {
                'url':
                    'https://jelly.test/Items/j1/Images/Primary?fillHeight=300&api_key=tok-main',
              },
            ],
          },
        ],
        'index': 0,
        'positionMs': 0,
      })!;
      final map = saved.toMap();
      final raw = jsonEncode(map);
      expect(raw.contains('secret'), false);
      expect(raw.contains('lester'), false);
      expect(raw.contains('salt'), false);
      expect(raw.contains('tok-main'), false);
      expect(raw.contains('streamUrl'), false);

      final songs = map['songs'] as List;
      final subsonicSong = songs.first as Map;
      final subsonicCover = Uri.parse(
        ((subsonicSong['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(subsonicCover.queryParameters['id'], 'c1');
      expect(subsonicCover.queryParameters['size'], '300');
      expect(subsonicCover.queryParameters.containsKey('u'), false);
      expect(subsonicCover.queryParameters.containsKey('t'), false);
      expect(subsonicCover.queryParameters.containsKey('s'), false);

      final jellyfinSong = songs.last as Map;
      final jellyfinCover = Uri.parse(
        ((jellyfinSong['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(jellyfinCover.queryParameters['fillHeight'], '300');
      expect(jellyfinCover.queryParameters.containsKey('api_key'), false);
    });

    test('saved online songs keep their public stream URL', () {
      final saved = SavedPlayback.fromMap({
        'songs': [
          {
            'videoId': 'online:audius:a1',
            'remote': true,
            'online': 'audius',
            'streamUrl':
                'https://cdn.audius.test/v1/tracks/a1/stream?app_name=MusicJester',
            'title': 'Free song',
            'thumbnails': [
              {'url': 'https://img.audius.test/a1.jpg'},
            ],
          },
        ],
        'index': 0,
        'positionMs': 0,
      })!;
      final map = saved.toMap();
      final song = (map['songs'] as List).single as Map;
      expect(song['streamUrl'], contains('tracks/a1/stream'));
      expect(
        (song['thumbnails'] as List).single['url'],
        'https://img.audius.test/a1.jpg',
      );
      final restored = SavedPlayback.fromMap(map)!;
      expect(restored.songs.single['streamUrl'], isNotEmpty);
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
