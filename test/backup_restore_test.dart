import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/backup_codec.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-backup-restore');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await GetIt.I.reset();
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'keeps search settings and lyrics offsets in backup and restore',
    () async {
      final settings = await SettingsManager.create();
      settings.setSearchSources({'local', 'downloads', 'streaming'});
      settings.setLyricsOffset('song-a', 1500);
      settings.setLyricsOffset('song-b', -500);

      final backup = settings.settingsForBackup;
      expect(backup['SEARCH_SOURCES'], ['local', 'downloads', 'streaming']);
      expect(backup['LYRICS_OFFSETS'], {'song-a': 1500, 'song-b': -500});

      final cleaned = BackupCodec.settingsForRestore(
        backup,
        SettingsManager.privateBackupKeys,
      );
      final restored = await SettingsManager.create();
      await restored.setSettings(cleaned);

      expect(restored.savedSearchSources, {'local', 'downloads', 'streaming'});
      expect(restored.lyricsOffsetFor('song-a'), 1500);
      expect(restored.lyricsOffsetFor('song-b'), -500);
    },
  );

  test(
    'restore replaces existing favourites, playlists, history and downloads',
    () async {
      final settings = await SettingsManager.create();
      settings.appFolder = tempDir.path;
      final favourites = await FavouritesManager.create();
      final library = await LibraryService.create();
      final history = await HistoryManager.create();
      final downloads = await DownloadManager.create();
      GetIt.I.registerSingleton<SettingsManager>(settings);
      GetIt.I.registerSingleton<FavouritesManager>(favourites);
      GetIt.I.registerSingleton<LibraryService>(library);
      GetIt.I.registerSingleton<HistoryManager>(history);
      GetIt.I.registerSingleton<DownloadManager>(downloads);
      final storage = await FileStorage.create();

      await favourites.add({
        'videoId': 'old-favourite',
        'title': 'Old favourite',
      });
      await library.setPlaylists({
        'CSTMPLold': {
          'title': 'Old playlist',
          'isPredefined': false,
          'songs': [],
        },
      });
      await history.songs.setHistory({
        'old-history': {'videoId': 'old-history', 'title': 'Old history'},
      });
      await downloads.setDownloads({
        'old-download': {
          'videoId': 'old-download',
          'title': 'Old download',
          'status': 'DELETED',
        },
      });

      final restored = await storage.applyBackup({
        'favourites': {
          'new-favourite': {
            'videoId': 'new-favourite',
            'title': 'New favourite',
            'createdAt': 1,
          },
        },
        'playlists': {
          'CSTMPLnew': {
            'title': 'New playlist',
            'iconId': 'musicNoteList',
            'isPredefined': false,
            'songs': [],
          },
        },
        'song_history': {
          'new-history': {'videoId': 'new-history', 'title': 'New history'},
        },
        'downloads': {
          'new-download': {
            'videoId': 'new-download',
            'title': 'New download',
            'status': 'DELETED',
          },
        },
      });

      expect(restored, isTrue);
      expect(favourites.songs.keys, ['new-favourite']);
      expect(library.playlists.keys, ['CSTMPLnew']);
      expect(history.songs.all.keys, ['new-history']);
      expect(downloads.downloads.keys, ['new-download']);
    },
  );

  test('does not include private keys in a backup', () async {
    final settings = await SettingsManager.create();
    settings.setLastFmApiKeys(apiKey: 'key', apiSecret: 'secret');
    settings.setLastFmSession(sessionKey: 'session', username: 'user');
    settings.jamendoClientId = 'jamendo';
    settings.setSearchSources({'local'});

    final backup = settings.settingsForBackup;
    expect(backup.containsKey('LASTFM_API_KEY'), false);
    expect(backup.containsKey('LASTFM_API_SECRET'), false);
    expect(backup.containsKey('LASTFM_SESSION_KEY'), false);
    expect(backup.containsKey('LASTFM_USERNAME'), false);
    expect(backup.containsKey('JAMENDO_CLIENT_ID'), false);
    expect(backup.containsKey('APP_FOLDER'), false);
    expect(backup['SEARCH_SOURCES'], ['local']);
  });
}
