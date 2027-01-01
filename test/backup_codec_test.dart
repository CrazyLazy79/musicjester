import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/backup_codec.dart';

void main() {
  group('Backup file checks', () {
    String backup(Map<String, dynamic> data, {String name = 'Music Jester'}) {
      return jsonEncode({'name': name, 'type': 'backup', 'data': data});
    }

    test('accepts Music Jester and Gyawun backups', () {
      for (final name in ['Music Jester', 'Gyawun']) {
        final data = BackupCodec.decode(
          backup({
            'settings': {'THEME_MODE': 1},
            'downloads': <String, dynamic>{},
          }, name: name),
        );
        expect(data, isNotNull);
        expect(data!['settings'], {'THEME_MODE': 1});
      }
    });

    test('rejects broken or unexpected backup content', () {
      expect(BackupCodec.decode('not json'), isNull);
      expect(BackupCodec.decode(jsonEncode([])), isNull);
      expect(
        BackupCodec.decode(jsonEncode({'name': 'Music Jester', 'type': 'x'})),
        isNull,
      );
      expect(
        BackupCodec.decode(
          jsonEncode({'name': 'Other App', 'type': 'backup', 'data': {}}),
        ),
        isNull,
      );
      expect(BackupCodec.decode(backup({'settings': 'bad'})), isNull);
      expect(BackupCodec.decode(backup({'downloads': []})), isNull);
    });
  });

  group('Backup restore helpers', () {
    test('removes private and unknown settings keys', () {
      final restored = BackupCodec.settingsForRestore(
        {
          'THEME_MODE': 2,
          'APP_FOLDER': '/private',
          'LASTFM_SESSION_KEY': 'secret',
          'UNKNOWN_SETTING': true,
        },
        {'APP_FOLDER', 'LASTFM_SESSION_KEY'},
      );
      expect(restored, {'THEME_MODE': 2});
    });

    test('drops unknown settings keys before restoring a backup', () async {
      final prepared = await prepareBackupForRestore(
        {
          'settings': {'THEME_MODE': 1, 'UNKNOWN_SETTING': true},
        },
        privateSettingsKeys: const {},
        fileExists: (_) async => false,
        isAllowedDownloadPath: (_) => false,
      );
      expect(prepared, isNotNull);
      expect(prepared!.settings, {'THEME_MODE': 1});
    });

    test('counts backup sections for the restore preview', () {
      final summary = BackupCodec.summary({
        'favourites': {'a': 1, 'b': 2},
        'playlists': {'p': 1},
        'downloads': 'bad',
        'settings': {'THEME_MODE': 1, 'LANGUAGE': 'en'},
      });
      expect(summary['favourites'], 2);
      expect(summary['playlists'], 1);
      expect(summary['downloads'], 0);
      expect(summary['history'], 0);
      expect(summary['settings'], 2);
    });

    test('marks missing downloads DELETED and keeps good files', () async {
      final restored = await BackupCodec.prepareDownloads(
        {
          'missing': {'status': 'DOWNLOADED', 'path': '/music/gone.m4a'},
          'present': {'status': 'DOWNLOADED', 'path': '/music/here.m4a'},
          'outside': {'status': 'DOWNLOADED', 'path': '/secret/file.m4a'},
          'noPath': {'status': 'DOWNLOADED'},
          'failed': {'status': 'FAILED', 'path': '/music/gone.m4a'},
          'broken': 'not a map',
        },
        (path) async => path == '/music/here.m4a' || path == '/secret/file.m4a',
        isAllowedPath: (path) => path.startsWith('/music/'),
      );

      expect(restored.containsKey('broken'), false);
      expect(restored['missing']['status'], 'DELETED');
      expect(restored['noPath']['status'], 'DELETED');
      expect(restored['present']['status'], 'DOWNLOADED');
      expect(restored['present']['path'], '/music/here.m4a');
      expect(restored['failed']['status'], 'FAILED');
      expect(restored['outside']['status'], 'DELETED');
      expect(restored['outside'].containsKey('path'), false);
    });

    test('clears outside paths from failed and paused downloads', () async {
      final restored = await BackupCodec.prepareDownloads(
        {
          'failed': {'status': 'FAILED', 'path': '/secret/file.m4a'},
          'paused': {'status': 'PAUSED', 'path': '/music/kept.m4a'},
          'deleted': {'status': 'DELETED', 'path': '/secret/other.m4a'},
        },
        (path) async => true,
        isAllowedPath: (path) => path.startsWith('/music/'),
      );
      expect(restored['failed']['status'], 'FAILED');
      expect(restored['failed'].containsKey('path'), false);
      expect(restored['deleted']['status'], 'DELETED');
      expect(restored['deleted'].containsKey('path'), false);
      expect(restored['paused']['status'], 'PAUSED');
      expect(restored['paused']['path'], '/music/kept.m4a');
    });

    test('fills a missing videoId and rejects a mismatched one', () async {
      Future<PreparedBackup?> prepare(Map<String, dynamic> song) {
        return prepareBackupForRestore(
          {
            'downloads': {'safe-id': song},
          },
          privateSettingsKeys: const {},
          fileExists: (_) async => false,
          isAllowedDownloadPath: (_) => false,
        );
      }

      final missing = await prepare({'title': 'Song', 'status': 'DELETED'});
      expect(missing, isNotNull);
      expect(missing!.downloads!['safe-id']['videoId'], 'safe-id');
      expect(
        await prepare({'videoId': 'other-id', 'status': 'DELETED'}),
        isNull,
      );
    });

    test(
      'fills a missing history videoId and rejects a mismatched one',
      () async {
        Future<PreparedBackup?> prepare(Map<String, dynamic> song) {
          return prepareBackupForRestore(
            {
              'song_history': {'history-id': song},
            },
            privateSettingsKeys: const {},
            fileExists: (_) async => false,
            isAllowedDownloadPath: (_) => false,
          );
        }

        final missing = await prepare({'title': 'Song'});
        expect(missing, isNotNull);
        expect(missing!.history!['history-id']['videoId'], 'history-id');
        expect(
          await prepare({'videoId': 'history-id', 'title': 'Song'}),
          isNotNull,
        );
        expect(await prepare({'videoId': 'other-id', 'title': 'Song'}), isNull);
        expect(await prepare({'videoId': '', 'title': 'Song'}), isNull);
        expect(await prepare({'videoId': 4, 'title': 'Song'}), isNull);
      },
    );

    test('rejects malformed equalizer settings in a backup', () async {
      Future<PreparedBackup?> prepare(Object? equalizer) {
        return prepareBackupForRestore(
          {
            'settings': {'EQUALIZER_PARAMETERS': equalizer},
          },
          privateSettingsKeys: const {},
          fileExists: (_) async => true,
          isAllowedDownloadPath: (_) => true,
        );
      }

      expect(await prepare({'bands': 'not a list'}), isNull);
      expect(
        await prepare({
          'bands': [
            {'index': 0, 'gain': 'loud'},
          ],
        }),
        isNull,
      );
      expect(await prepare({'notBands': []}), isNull);
      expect(
        await prepare({
          'bands': [
            {'index': 0, 'gain': 0.5, 'min': -1, 'max': 1},
          ],
        }),
        isNotNull,
      );
      expect(await prepare(<String, dynamic>{}), isNotNull);
      expect(
        await prepare({
          'bands': [
            {'index': 0, 'gain': 20.0},
          ],
        }),
        isNull,
      );
      expect(
        await prepare({
          'bands': [
            for (var i = 0; i < 33; i++) {'index': i, 'gain': 0.0},
          ],
        }),
        isNull,
      );
    });

    test('rejects extreme loudness gain in a backup', () async {
      Future<PreparedBackup?> prepare(Object? gain) {
        return prepareBackupForRestore(
          {
            'settings': {'LOUDNESS_TARGET_GAIN': gain},
          },
          privateSettingsKeys: const {},
          fileExists: (_) async => true,
          isAllowedDownloadPath: (_) => true,
        );
      }

      expect(await prepare(5.0), isNull);
      expect(await prepare(-5.0), isNull);
      expect(await prepare(0.5), isNotNull);
    });

    test('rejects unsafe download keys and video IDs', () async {
      Future<PreparedBackup?> prepare(String key, String videoId) {
        return prepareBackupForRestore(
          {
            'downloads': {
              key: {'videoId': videoId, 'title': 'Song', 'status': 'DELETED'},
            },
          },
          privateSettingsKeys: const {},
          fileExists: (_) async => false,
          isAllowedDownloadPath: (_) => false,
        );
      }

      expect(await prepare('../../escape', 'safe-id'), isNull);
      expect(await prepare('safe-id', '../escape'), isNull);
      expect(await prepare('bad/name', 'safe-id'), isNull);
      expect(await prepare('safe-id', 'safe-id'), isNotNull);
    });

    test(
      'settings preflight uses the same rules as settings manager',
      () async {
        Future<PreparedBackup?> prepare(Map<String, dynamic> settings) {
          return prepareBackupForRestore(
            {'settings': settings},
            privateSettingsKeys: const {},
            fileExists: (_) async => false,
            isAllowedDownloadPath: (_) => false,
          );
        }

        for (final bad in <Map<String, dynamic>>[
          {'THEME_MODE': 1.5},
          {'THEME_MODE': 9},
          {'ACCENT_COLOR': 'red'},
          {'STREAMING_QUALITY': 5},
          {'DOWNLOAD_QUALITY': -1},
          {
            'EQUALIZER_PARAMETERS': {
              'bands': [
                {'gain': 'loud'},
              ],
            },
          },
          {'CROSSFADE_SECONDS': 2.5},
          {'CROSSFADE_SECONDS': -2},
          {
            'SEARCH_SOURCES': ['local', 3],
          },
          {
            'LYRICS_OFFSETS': {'song-a': 'bad'},
          },
          {
            'LYRICS_OFFSETS': {'song-a': double.nan},
          },
        ]) {
          expect(await prepare(bad), isNull, reason: '$bad');
        }
        expect(
          await prepare({
            'THEME_MODE': 1,
            'ACCENT_COLOR': 0xFF112233,
            'CROSSFADE_SECONDS': 4,
            'SEARCH_SOURCES': ['local'],
            'LYRICS_OFFSETS': {'song-a': 500},
          }),
          isNotNull,
        );
      },
    );
  });
}
