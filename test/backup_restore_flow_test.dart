import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/settings/backup_storage/cubit/backup_storage_cubit.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

class _FakeRestorePrompts implements BackupRestorePrompts {
  _FakeRestorePrompts({this.contents});

  String? contents;
  Object? pickError;
  Completer<void>? pickGate;
  bool confirmRestoreValue = true;
  Object? confirmRestoreError;
  bool findDownloadsValue = true;
  Object? findDownloadsError;
  String? folder;
  Object? pickFolderError;
  bool linkFilesValue = true;
  Object? linkFilesError;

  final List<String> calls = [];
  Map<String, int>? summary;
  int? missing;
  int? linkCount;
  String? appFolder;
  List<String>? recentFolders;
  bool noMatchesShown = false;

  @override
  Future<String?> pickBackupFile() async {
    calls.add('pickBackupFile');
    if (pickError != null) throw pickError!;
    await pickGate?.future;
    return contents;
  }

  @override
  Future<bool> confirmRestore(Map<String, int> summary) async {
    calls.add('confirmRestore');
    this.summary = summary;
    if (confirmRestoreError != null) throw confirmRestoreError!;
    return confirmRestoreValue;
  }

  @override
  Future<bool> confirmFindDownloads(int missing) async {
    calls.add('confirmFindDownloads');
    this.missing = missing;
    if (findDownloadsError != null) throw findDownloadsError!;
    return findDownloadsValue;
  }

  @override
  Future<String?> pickDownloadFolder({
    required String appFolder,
    required List<String> recentFolders,
  }) async {
    calls.add('pickDownloadFolder');
    this.appFolder = appFolder;
    this.recentFolders = recentFolders;
    if (pickFolderError != null) throw pickFolderError!;
    return folder;
  }

  @override
  void showNoMatchingDownloads() {
    calls.add('showNoMatchingDownloads');
    noMatchesShown = true;
  }

  @override
  Future<bool> confirmLinkFiles(int count) async {
    calls.add('confirmLinkFiles');
    linkCount = count;
    if (linkFilesError != null) throw linkFilesError!;
    return linkFilesValue;
  }
}

String _backup(Map<String, dynamic> data) {
  return jsonEncode({
    'name': 'Music Jester',
    'type': 'backup',
    'version': 2,
    'data': data,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-backup-flow');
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
      BackupStorageCubit cubit,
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
    final cubit = BackupStorageCubit();
    addTearDown(cubit.close);
    return (
      settings: settings,
      favourites: favourites,
      library: library,
      history: history,
      downloads: downloads,
      storage: storage,
      cubit: cubit,
    );
  }

  test('restore applies the backup and relinks missing downloads', () async {
    final env = await createEnv();
    final movedDir = Directory('${tempDir.path}/moved');
    await movedDir.create();
    final movedName = FileStorage.musicFileName('Moved song');
    final movedFile = File('${movedDir.path}/$movedName');
    await movedFile.writeAsBytes([1, 2, 3]);
    final oldPath = '${tempDir.path}/old/$movedName';

    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'favourites': {
          'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
        },
        'downloads': {
          'moved-id': {
            'videoId': 'moved-id',
            'title': 'Moved song',
            'status': 'DOWNLOADED',
            'path': oldPath,
          },
        },
      }),
    )..folder = movedDir.path;

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, [
      'pickBackupFile',
      'confirmRestore',
      'confirmFindDownloads',
      'pickDownloadFolder',
      'confirmLinkFiles',
    ]);
    expect(prompts.summary!['favourites'], 1);
    expect(prompts.summary!['downloads'], 1);
    expect(prompts.missing, 1);
    expect(prompts.linkCount, 1);
    expect(prompts.appFolder, tempDir.path);
    expect(prompts.recentFolders, isEmpty);

    expect(env.favourites.songs.keys, ['new-favourite']);
    final restored = env.downloads.getDownload('moved-id')!;
    expect(restored['status'], 'DOWNLOADED');
    expect(restored['path'], movedFile.path);
    expect(env.settings.recentFolders, [movedDir.path]);
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 1);
  });

  test('restore skips relink when the user skips missing downloads', () async {
    final env = await createEnv();
    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'downloads': {
          'missing-id': {
            'videoId': 'missing-id',
            'title': 'Missing song',
            'status': 'DELETED',
          },
        },
      }),
    )..findDownloadsValue = false;

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, [
      'pickBackupFile',
      'confirmRestore',
      'confirmFindDownloads',
    ]);
    expect(env.downloads.downloads.keys, ['missing-id']);
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test(
    'restore does not ask about relinking when no downloads are missing',
    () async {
      final env = await createEnv();
      final prompts = _FakeRestorePrompts(
        contents: _backup({
          'favourites': {
            'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
          },
        }),
      );

      await env.cubit.restoreBackup(prompts);

      expect(prompts.calls, ['pickBackupFile', 'confirmRestore']);
      expect(env.favourites.songs.keys, ['new-favourite']);
      final result = env.cubit.state.lastResult;
      expect(result, isA<RestoreSuccess>());
      expect((result as RestoreSuccess).relinked, 0);
    },
  );

  test('restore reports success with no links when no files match', () async {
    final env = await createEnv();
    final emptyDir = Directory('${tempDir.path}/empty');
    await emptyDir.create();
    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'downloads': {
          'missing-id': {
            'videoId': 'missing-id',
            'title': 'Missing song',
            'status': 'DELETED',
          },
        },
      }),
    )..folder = emptyDir.path;

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, [
      'pickBackupFile',
      'confirmRestore',
      'confirmFindDownloads',
      'pickDownloadFolder',
      'showNoMatchingDownloads',
    ]);
    expect(prompts.noMatchesShown, isTrue);
    expect(env.settings.recentFolders, [emptyDir.path]);
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test('restore keeps success when the user cancels linking files', () async {
    final env = await createEnv();
    final movedDir = Directory('${tempDir.path}/moved');
    await movedDir.create();
    final movedFile = File(
      '${movedDir.path}/${FileStorage.musicFileName('Moved song')}',
    );
    await movedFile.writeAsBytes([1, 2, 3]);
    final prompts =
        _FakeRestorePrompts(
            contents: _backup({
              'downloads': {
                'moved-id': {
                  'videoId': 'moved-id',
                  'title': 'Moved song',
                  'status': 'DELETED',
                },
              },
            }),
          )
          ..folder = movedDir.path
          ..linkFilesValue = false;

    await env.cubit.restoreBackup(prompts);

    expect(prompts.linkCount, 1);
    expect(env.downloads.getDownload('moved-id')!['status'], 'DELETED');
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test('restore keeps success when the folder picker throws', () async {
    final env = await createEnv();
    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'downloads': {
          'missing-id': {
            'videoId': 'missing-id',
            'title': 'Missing song',
            'status': 'DELETED',
          },
        },
      }),
    )..pickFolderError = Exception('folder picker failed');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, [
      'pickBackupFile',
      'confirmRestore',
      'confirmFindDownloads',
      'pickDownloadFolder',
    ]);
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test('restore keeps success when the link dialog throws', () async {
    final env = await createEnv();
    final movedDir = Directory('${tempDir.path}/moved');
    await movedDir.create();
    final movedFile = File(
      '${movedDir.path}/${FileStorage.musicFileName('Moved song')}',
    );
    await movedFile.writeAsBytes([1, 2, 3]);
    final prompts =
        _FakeRestorePrompts(
            contents: _backup({
              'downloads': {
                'moved-id': {
                  'videoId': 'moved-id',
                  'title': 'Moved song',
                  'status': 'DELETED',
                },
              },
            }),
          )
          ..folder = movedDir.path
          ..linkFilesError = Exception('link dialog failed');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.linkCount, 1);
    expect(env.downloads.getDownload('moved-id')!['status'], 'DELETED');
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test(
    'restore stops without a result when confirmation is canceled',
    () async {
      final env = await createEnv();
      await env.favourites.add({'videoId': 'old-favourite', 'title': 'Old'});
      final prompts = _FakeRestorePrompts(
        contents: _backup({
          'favourites': {
            'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
          },
        }),
      )..confirmRestoreValue = false;

      await env.cubit.restoreBackup(prompts);

      expect(prompts.calls, ['pickBackupFile', 'confirmRestore']);
      expect(env.favourites.songs.keys, ['old-favourite']);
      expect(env.cubit.state.lastResult, isNull);
    },
  );

  test('restore reports failure when the backup file is not valid', () async {
    final env = await createEnv();
    await env.favourites.add({'videoId': 'old-favourite', 'title': 'Old'});
    final prompts = _FakeRestorePrompts(contents: 'not a backup');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, ['pickBackupFile']);
    expect(env.favourites.songs.keys, ['old-favourite']);
    expect(env.cubit.state.lastResult, isA<RestoreFailure>());
  });

  test('restore reports failure when reading the backup file throws', () async {
    final env = await createEnv();
    final prompts = _FakeRestorePrompts()
      ..pickError = Exception('disk read failed');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, ['pickBackupFile']);
    expect(env.cubit.state.lastResult, isA<RestoreFailure>());
  });

  test(
    'restore reports failure when the backup data cannot be applied',
    () async {
      final env = await createEnv();
      await env.favourites.add({'videoId': 'old-favourite', 'title': 'Old'});
      final prompts = _FakeRestorePrompts(
        contents: _backup({
          'favourites': {
            'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
          },
          'playlists': {'bad': 'not a map'},
        }),
      );

      await env.cubit.restoreBackup(prompts);

      expect(prompts.calls, ['pickBackupFile', 'confirmRestore']);
      expect(env.favourites.songs.keys, ['old-favourite']);
      expect(env.cubit.state.lastResult, isA<RestoreFailure>());
    },
  );

  test('restore reports failure when confirmation throws', () async {
    final env = await createEnv();
    await env.favourites.add({'videoId': 'old-favourite', 'title': 'Old'});
    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'favourites': {
          'new-favourite': {'videoId': 'new-favourite', 'title': 'New'},
        },
      }),
    )..confirmRestoreError = Exception('dialog failed');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, ['pickBackupFile', 'confirmRestore']);
    expect(env.favourites.songs.keys, ['old-favourite']);
    expect(env.cubit.state.lastResult, isA<RestoreFailure>());
  });

  test('restore keeps success when the missing files prompt throws', () async {
    final env = await createEnv();
    final prompts = _FakeRestorePrompts(
      contents: _backup({
        'downloads': {
          'missing-id': {
            'videoId': 'missing-id',
            'title': 'Missing song',
            'status': 'DELETED',
          },
        },
      }),
    )..findDownloadsError = Exception('download prompt failed');

    await env.cubit.restoreBackup(prompts);

    expect(prompts.calls, [
      'pickBackupFile',
      'confirmRestore',
      'confirmFindDownloads',
    ]);
    final result = env.cubit.state.lastResult;
    expect(result, isA<RestoreSuccess>());
    expect((result as RestoreSuccess).relinked, 0);
  });

  test('restore ignores a second request while one is running', () async {
    final env = await createEnv();
    final gate = Completer<void>();
    final first = _FakeRestorePrompts(contents: _backup({}))..pickGate = gate;
    final second = _FakeRestorePrompts(contents: _backup({}));

    final running = env.cubit.restoreBackup(first);
    await env.cubit.restoreBackup(second);

    expect(second.calls, isEmpty);
    expect(env.cubit.state.isBusy, isTrue);
    expect(env.cubit.state.lastResult, isNull);
    gate.complete();
    await running;
    expect(env.cubit.state.isBusy, isFalse);
    expect(env.cubit.state.lastResult, isA<RestoreSuccess>());
  });

  test('backup is ignored while a restore is running', () async {
    final env = await createEnv();
    final gate = Completer<void>();
    final prompts = _FakeRestorePrompts(contents: _backup({}))..pickGate = gate;

    final running = env.cubit.restoreBackup(prompts);
    await env.cubit.backup(action: 'Save', items: const []);

    expect(env.cubit.state.isBusy, isTrue);
    expect(env.cubit.state.lastResult, isNull);
    gate.complete();
    await running;
    expect(env.cubit.state.isBusy, isFalse);
    expect(env.cubit.state.lastResult, isA<RestoreSuccess>());
  });

  test(
    'restore stops without a result when the file picker is canceled',
    () async {
      final env = await createEnv();
      final prompts = _FakeRestorePrompts();

      await env.cubit.restoreBackup(prompts);

      expect(prompts.calls, ['pickBackupFile']);
      expect(env.cubit.state.lastResult, isNull);
    },
  );
}
