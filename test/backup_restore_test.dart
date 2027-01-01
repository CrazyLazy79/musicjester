import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/backup_codec.dart';
import 'package:gyawun/services/backup_restore.dart';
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

  Future<
    ({
      SettingsManager settings,
      FavouritesManager favourites,
      LibraryService library,
      HistoryManager history,
      DownloadManager downloads,
      FileStorage storage,
    })
  >
  createEnv() async {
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
    GetIt.I.registerSingleton<FileStorage>(storage);
    return (
      settings: settings,
      favourites: favourites,
      library: library,
      history: history,
      downloads: downloads,
      storage: storage,
    );
  }

  Future<void> populateOld(env) async {
    await env.settings.setSettings({
      'SEARCH_SOURCES': ['local'],
      'THEME_MODE': 2,
      'LASTFM_API_KEY': 'old-key',
      'LASTFM_API_SECRET': 'old-secret',
    });
    await env.favourites.add({
      'videoId': 'old-favourite',
      'title': 'Old favourite',
    });
    await env.library.setPlaylists({
      'CSTMPLold': {
        'title': 'Old playlist',
        'isPredefined': false,
        'songs': [],
      },
    });
    await env.history.songs.setHistory({
      'old-history': {'videoId': 'old-history', 'title': 'Old history'},
    });
    await env.downloads.setDownloads({
      'old-download': {
        'videoId': 'old-download',
        'title': 'Old download',
        'status': 'DELETED',
      },
    });
  }

  Future<void> waitFor(
    Future<bool> Function() condition, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      if (await condition()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('Condition was not met in time.');
  }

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

  test('malformed backup keeps populated data unchanged', () async {
    final env = await createEnv();
    await populateOld(env);

    final badBackups = <Map<String, dynamic>>[
      {
        'favourites': {
          'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
        },
        'playlists': {'bad': 'not a map'},
      },
      {
        'favourites': {'bad': 'not a map'},
      },
      {
        'playlists': {
          'bad': {'title': 'Bad playlist', 'songs': 'not a list'},
        },
      },
      {
        'song_history': {'bad': 'not a map'},
      },
      {
        'downloads': {'bad': 'not a map'},
      },
      {
        'settings': {'SEARCH_SOURCES': 'local'},
        'favourites': {
          'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
        },
      },
    ];

    for (final backup in badBackups) {
      expect(await env.storage.applyBackup(backup), isFalse);
      expect(env.favourites.songs.keys, ['old-favourite']);
      expect(env.library.playlists.keys, ['CSTMPLold']);
      expect(env.history.songs.all.keys, ['old-history']);
      expect(env.downloads.downloads.keys, ['old-download']);
      expect(env.settings.savedSearchSources, {'local'});
      expect(env.settings.lastFmApiKey, 'old-key');
    }
  });

  test('invalid settings backup is rejected before changing data', () async {
    final env = await createEnv();
    await populateOld(env);

    final restored = await env.storage.applyBackup({
      'favourites': {
        'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
      },
      'settings': {
        'THEME_MODE': 999,
        'SEARCH_SOURCES': ['streaming'],
      },
    });

    expect(restored, isFalse);
    expect(env.favourites.songs.keys, ['old-favourite']);
    expect(env.settings.savedSearchSources, {'local'});
  });

  test(
    'failed restore after downloads rolls back data and unsticks downloads',
    () async {
      final env = await createEnv();
      await populateOld(env);
      await env.downloads.setDownloads({
        'old-download': {
          'videoId': 'old-download',
          'title': 'Old download',
          'status': 'DOWNLOADING',
        },
      });
      final service = BackupRestoreService(
        settings: env.settings,
        favourites: env.favourites,
        library: env.library,
        history: env.history.songs,
        downloads: env.downloads,
        debugAfterDownloads: () async {
          throw StateError('simulated write failure');
        },
      );

      final restored = await service.applyBackup({
        'favourites': {
          'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
        },
        'playlists': {
          'CSTMPLnew': {
            'title': 'New playlist',
            'isPredefined': false,
            'songs': [],
          },
        },
        'song_history': {
          'new-history': {'videoId': 'new-history', 'title': 'New'},
        },
        'downloads': {
          'new-download': {
            'videoId': 'new-download',
            'title': 'New download',
            'status': 'DELETED',
          },
        },
        'settings': {
          'SEARCH_SOURCES': ['streaming'],
        },
      });

      expect(restored, isFalse);
      expect(env.favourites.songs.keys, ['old-favourite']);
      expect(env.library.playlists.keys, ['CSTMPLold']);
      expect(env.history.songs.all.keys, ['old-history']);
      expect(env.downloads.downloads.keys, ['old-download']);
      final oldDownload = env.downloads.getDownload('old-download')!;
      expect(oldDownload['status'], isNot(anyOf('DOWNLOADING', 'QUEUED')));
      expect(
        env.downloads.downloadsNotifier.value.map((song) => song['videoId']),
        contains('old-download'),
      );
      expect(env.settings.savedSearchSources, {'local'});
      expect(env.settings.lastFmApiKey, 'old-key');
      expect(env.settings.lastFmApiSecret, 'old-secret');
    },
  );

  test('restore fills a missing song history videoId', () async {
    final env = await createEnv();

    final restored = await env.storage.applyBackup({
      'song_history': {
        'history-id': {'title': 'History song'},
      },
    });

    expect(restored, isTrue);
    final entry = Map<String, dynamic>.from(
      env.history.songs.all['history-id'] as Map,
    );
    expect(entry['videoId'], 'history-id');
    await env.history.songs.remove(entry);
    expect(env.history.songs.all, isEmpty);
  });

  test('restore stops active and queued downloads from old data', () async {
    final env = await createEnv();
    final data = Uint8List.fromList([
      0x1A,
      0x45,
      0xDF,
      0xA3,
      ...List<int>.generate(12, (i) => i + 1),
    ]);
    final controllers = <StreamController<List<int>>>[];
    var openStreams = 0;
    env.downloads.debugTransferSource = (
      totalBytes: data.length,
      openStream: (start, end) {
        openStreams++;
        final controller = StreamController<List<int>>();
        controllers.add(controller);
        return controller.stream;
      },
    );

    final runs = [
      for (var i = 0; i < 4; i++)
        env.downloads.downloadSong({'videoId': 'old$i', 'title': 'Old $i'}),
    ];
    await waitFor(
      () async =>
          env.downloads.getDownload('old3')?['status'] == 'QUEUED' &&
          controllers.length == 3,
    );

    final restored = await env.storage.applyBackup({
      'downloads': {
        'new-download': {
          'videoId': 'new-download',
          'title': 'New download',
          'status': 'DELETED',
        },
      },
    });
    expect(restored, isTrue);
    expect(env.downloads.downloads.keys, ['new-download']);
    expect(env.downloads.getDownloadQueue(), isEmpty);
    expect(openStreams, 3);

    for (final controller in controllers) {
      controller.add(data);
      await controller.close();
    }
    await Future.wait(runs);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(env.downloads.downloads.keys, ['new-download']);
    expect(env.downloads.getDownloadQueue(), isEmpty);
    expect(openStreams, 3);
  });

  test(
    'restore removes old files only when new downloads do not use them',
    () async {
      final env = await createEnv();
      final oldFile = File('${env.storage.musicPath}/old-download.m4a');
      final keptFile = File('${env.storage.musicPath}/kept-download.m4a');
      await Directory(env.storage.musicPath).create(recursive: true);
      await oldFile.writeAsBytes([1, 2, 3]);
      await keptFile.writeAsBytes([4, 5, 6]);
      await env.downloads.setDownloads({
        'old-download': {
          'videoId': 'old-download',
          'title': 'Old download',
          'status': 'DOWNLOADED',
          'path': oldFile.path,
        },
        'kept-download': {
          'videoId': 'kept-download',
          'title': 'Kept download',
          'status': 'DOWNLOADED',
          'path': keptFile.path,
        },
      });

      final restored = await env.storage.applyBackup({
        'downloads': {
          'new-download': {
            'videoId': 'new-download',
            'title': 'New download',
            'status': 'DOWNLOADED',
            'path': keptFile.path,
          },
        },
      });

      expect(restored, isTrue);
      expect(oldFile.existsSync(), isFalse);
      expect(keptFile.existsSync(), isTrue);
      expect(env.downloads.downloads.keys, ['new-download']);
    },
  );

  test('restore refuses download paths outside the music folder', () async {
    final env = await createEnv();
    final outside = File('${tempDir.path}/private-document.txt');
    await outside.writeAsString('do not delete me');
    await env.downloads.setDownloads({
      'old-outside': {
        'videoId': 'old-outside',
        'title': 'Old outside',
        'status': 'DOWNLOADED',
        'path': outside.path,
      },
    });

    final restored = await env.storage.applyBackup({
      'downloads': {
        'new-outside': {
          'videoId': 'new-outside',
          'title': 'New outside',
          'status': 'DOWNLOADED',
          'path': outside.path,
        },
      },
    });

    expect(restored, isTrue);
    expect(env.downloads.getDownload('new-outside')!['status'], 'DELETED');
    expect(
      env.downloads.getDownload('new-outside')!.containsKey('path'),
      false,
    );
    expect(await outside.exists(), isTrue);
    expect(await outside.readAsString(), 'do not delete me');
  });

  test('does not include private keys in a backup', () async {
    final settings = await SettingsManager.create();
    settings.setLastFmApiKeys(apiKey: 'key', apiSecret: 'secret');
    settings.setLastFmSession(sessionKey: 'session', username: 'user');
    settings.jamendoClientId = 'jamendo';
    settings.visitorId = 'visitor-secret';
    settings.apiKey = 'api-key-secret';
    settings.setSearchSources({'local'});

    final backup = settings.settingsForBackup;
    expect(backup.containsKey('LASTFM_API_KEY'), false);
    expect(backup.containsKey('LASTFM_API_SECRET'), false);
    expect(backup.containsKey('LASTFM_SESSION_KEY'), false);
    expect(backup.containsKey('LASTFM_USERNAME'), false);
    expect(backup.containsKey('JAMENDO_CLIENT_ID'), false);
    expect(backup.containsKey('YT_VISITOR_ID'), false);
    expect(backup.containsKey('YT_API_KEY'), false);
    expect(backup.containsKey('APP_FOLDER'), false);
    expect(backup['SEARCH_SOURCES'], ['local']);
  });
}
