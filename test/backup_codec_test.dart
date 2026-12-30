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
          jsonEncode({
            'name': 'Other App',
            'type': 'backup',
            'data': {},
          }),
        ),
        isNull,
      );
      expect(BackupCodec.decode(backup({'settings': 'bad'})), isNull);
      expect(BackupCodec.decode(backup({'downloads': []})), isNull);
    });
  });

  group('Backup restore helpers', () {
    test('removes private settings keys', () {
      final restored = BackupCodec.settingsForRestore(
        {
          'THEME_MODE': 2,
          'APP_FOLDER': '/private',
          'LASTFM_SESSION_KEY': 'secret',
        },
        {'APP_FOLDER', 'LASTFM_SESSION_KEY'},
      );
      expect(restored, {'THEME_MODE': 2});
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
          'missing': {'status': 'DOWNLOADED', 'path': '/gone.m4a'},
          'present': {'status': 'DOWNLOADED', 'path': '/here.m4a'},
          'noPath': {'status': 'DOWNLOADED'},
          'failed': {'status': 'FAILED', 'path': '/gone.m4a'},
          'broken': 'not a map',
        },
        (path) async => path == '/here.m4a',
      );

      expect(restored.containsKey('broken'), false);
      expect(restored['missing']['status'], 'DELETED');
      expect(restored['noPath']['status'], 'DELETED');
      expect(restored['present']['status'], 'DOWNLOADED');
      expect(restored['present']['path'], '/here.m4a');
      expect(restored['failed']['status'], 'FAILED');
    });
  });
}
