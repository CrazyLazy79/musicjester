import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/backup_codec.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/utils/desktop_file_picker.dart';

part 'backup_storage_state.dart';

class BackupStorageCubit extends Cubit<BackupStorageState> {
  final SettingsManager _settingsManager = GetIt.I<SettingsManager>();
  final FileStorage _fileStorage = GetIt.I<FileStorage>();
  final DownloadManager _downloadsManager = GetIt.I<DownloadManager>();
  final LibraryService _library = GetIt.I<LibraryService>();

  late final VoidCallback _listener;

  BackupStorageCubit()
    : super(
        BackupStorageState(
          appFolder: GetIt.I<SettingsManager>().appFolder,
          defaultPath: FileStorage.defaultPath,
        ),
      ) {
    _listener = _emit;
    _settingsManager.addListener(_listener);
  }

  void _emit() {
    if (isClosed) return;
    emit(
      state.copyWith(
        appFolder: _settingsManager.appFolder,
        lastResult: null, // clear one-shot result
      ),
    );
  }

  Future<void> setAppFolder(String path) async {
    _settingsManager.appFolder = path;
    await _fileStorage.setupPaths();
    await _settingsManager.addRecentFolder(_settingsManager.appFolder);
  }

  Future<void> restore(BuildContext context) async {
    final file = await _fileStorage.pickBackupFile(context);
    if (file == null) return;
    Map<String, dynamic>? data;
    try {
      data = BackupCodec.decode(await file.readAsString());
    } catch (_) {
      data = null;
    }
    if (data == null) {
      emit(state.copyWith(lastResult: const RestoreFailure()));
      return;
    }
    if (!context.mounted) return;
    final summary = BackupCodec.summary(data);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          'The backup has:\n'
          '• ${summary['favourites']} favourites\n'
          '• ${summary['playlists']} playlists\n'
          '• ${summary['history']} history entries\n'
          '• ${summary['downloads']} downloaded tracks\n'
          '• ${summary['settings']} settings',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await _fileStorage.applyBackup(data);
    var relinked = 0;
    if (success) {
      try {
        await _fileStorage.setupPaths();
        await _downloadsManager.reInit();
        await _library.reInit();
      } catch (e, s) {
        AppLogger.error(
          'backup',
          'Restore reload failed',
          error: e,
          stackTrace: s,
        );
        emit(state.copyWith(lastResult: const RestoreFailure()));
        return;
      }
      final missing = _downloadsManager.missingDownloadCount;
      if (missing > 0 && context.mounted) {
        final findFiles = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Find downloaded files?'),
            content: Text(
              '$missing downloaded tracks are not in their old folder. '
              'Choose the folder where the files are now, or skip this step '
              'and download them again later.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Skip'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Choose folder'),
              ),
            ],
          ),
        );
        if (findFiles == true && context.mounted) {
          final folder = await pickDirectory(
            context,
            initialDirectory: _settingsManager.appFolder.isEmpty
                ? null
                : _settingsManager.appFolder,
            recentDirectories: _settingsManager.recentFolders,
          );
          if (folder != null && context.mounted) {
            relinked = await _relinkFromFolder(context, folder);
          }
        }
      }
    }
    emit(
      state.copyWith(
        lastResult: success
            ? RestoreSuccess(relinked: relinked)
            : const RestoreFailure(),
      ),
    );
  }

  Future<int> _relinkFromFolder(BuildContext context, String folder) async {
    await _settingsManager.addRecentFolder(folder);
    final updates = await _downloadsManager.findRelinkUpdates(folder);
    if (updates.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No matching downloaded files were found.'),
          ),
        );
      }
      return 0;
    }
    if (!context.mounted) return 0;
    final link = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Link matching files?'),
        content: Text(
          '${updates.length} downloaded tracks were found in that folder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Link files'),
          ),
        ],
      ),
    );
    if (link != true) return 0;
    return _downloadsManager.applyRelinkUpdates(updates);
  }

  Future<void> backup({required String action, required List items}) async {
    final Map backup = {
      'name': 'Music Jester',
      'type': 'backup',
      'version': 2,
      'data': {},
    };

    if (items.contains('playlists')) {
      backup['data']['playlists'] = GetIt.I<LibraryService>().playlists;
    }

    if (items.contains('settings')) {
      backup['data']['settings'] = GetIt.I<SettingsManager>().settingsForBackup;
    }

    if (items.contains('favourites')) {
      Map favourites = GetIt.I<FavouritesManager>().songs;
      backup['data']['favourites'] = favourites;
    }

    if (items.contains('song history')) {
      Map history = GetIt.I<HistoryManager>().songs.all;
      backup['data']['song_history'] = history;
    }

    if (items.contains('downloads')) {
      Map downloads = GetIt.I<DownloadManager>().downloads;
      backup['data']['downloads'] = downloads;
    }

    String? path;
    if (action == 'Save') {
      path = await _fileStorage.saveBackUp(backup);
    } else {
      path = await _fileStorage.shareBackUp(backup);
    }

    emit(
      state.copyWith(
        lastResult: (path.isEmpty)
            ? const BackupFailure()
            : BackupSuccess(path),
      ),
    );
  }

  @override
  Future<void> close() {
    _settingsManager.removeListener(_listener);
    return super.close();
  }
}
