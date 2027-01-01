import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/backup_codec.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';

part 'backup_storage_state.dart';

/// User interactions that the restore flow needs from the screen.
abstract class BackupRestorePrompts {
  /// The text of the selected backup file, or null when the user cancels.
  Future<String?> pickBackupFile();

  Future<bool> confirmRestore(Map<String, int> summary);

  Future<bool> confirmFindDownloads(int missing);

  Future<String?> pickDownloadFolder({
    required String appFolder,
    required List<String> recentFolders,
  });

  void showNoMatchingDownloads();

  Future<bool> confirmLinkFiles(int count);
}

class BackupStorageCubit extends Cubit<BackupStorageState> {
  final SettingsManager _settingsManager = GetIt.I<SettingsManager>();
  final FileStorage _fileStorage = GetIt.I<FileStorage>();
  final DownloadManager _downloadsManager = GetIt.I<DownloadManager>();
  final LibraryService _library = GetIt.I<LibraryService>();

  late final VoidCallback _listener;
  bool _busy = false;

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

  void _emitResult(BackupResult result) {
    if (isClosed) return;
    emit(state.copyWith(lastResult: result));
  }

  void _emitBusy(bool value) {
    if (isClosed) return;
    emit(state.copyWith(isBusy: value, lastResult: state.lastResult));
  }

  Future<void> setAppFolder(String path) async {
    if (isClosed || _busy) return;
    _settingsManager.appFolder = path;
    await _fileStorage.setupPaths();
    await _settingsManager.addRecentFolder(_settingsManager.appFolder);
  }

  /// Runs the full restore flow: reads the backup file, confirms it with the
  /// user, applies the data, offers to relink missing downloads and emits one
  /// result.
  Future<void> restoreBackup(BackupRestorePrompts prompts) async {
    if (isClosed || _busy) return;
    _busy = true;
    _emitBusy(true);
    try {
      await _runRestore(prompts);
    } catch (e, s) {
      AppLogger.error(
        'backup',
        'Could not restore backup',
        error: e,
        stackTrace: s,
      );
      if (!isClosed) _emitResult(const RestoreFailure());
    } finally {
      _busy = false;
      _emitBusy(false);
    }
  }

  Future<void> _runRestore(BackupRestorePrompts prompts) async {
    String? raw;
    try {
      raw = await prompts.pickBackupFile();
    } catch (e, s) {
      AppLogger.error(
        'backup',
        'Could not read backup file',
        error: e,
        stackTrace: s,
      );
      _emitResult(const RestoreFailure());
      return;
    }
    if (raw == null || isClosed) return;

    final data = BackupCodec.decode(raw);
    if (data == null) {
      _emitResult(const RestoreFailure());
      return;
    }

    final confirmed = await prompts.confirmRestore(BackupCodec.summary(data));
    if (!confirmed || isClosed) return;

    final missing = await _restoreData(data);
    if (missing == null || isClosed) return;

    final relinked = missing > 0
        ? await _relinkMissingDownloads(prompts, missing)
        : 0;
    if (isClosed) return;
    _emitResult(RestoreSuccess(relinked: relinked));
  }

  Future<int> _relinkMissingDownloads(
    BackupRestorePrompts prompts,
    int missing,
  ) async {
    var relinked = 0;
    try {
      final findFiles = await prompts.confirmFindDownloads(missing);
      if (!findFiles || isClosed) return 0;
      final folder = await prompts.pickDownloadFolder(
        appFolder: _settingsManager.appFolder,
        recentFolders: _settingsManager.recentFolders,
      );
      if (folder == null || isClosed) return 0;
      await _settingsManager.addRecentFolder(folder);
      final updates = await _downloadsManager.findRelinkUpdates(folder);
      if (isClosed) return 0;
      if (updates.isEmpty) {
        prompts.showNoMatchingDownloads();
      } else {
        final link = await prompts.confirmLinkFiles(updates.length);
        if (link && !isClosed) {
          relinked = await _downloadsManager.applyRelinkUpdates(updates);
        }
      }
    } catch (e, s) {
      AppLogger.error(
        'backup',
        'Could not relink downloads',
        error: e,
        stackTrace: s,
      );
    }
    return relinked;
  }

  /// Applies backup data that was already decoded and confirmed.
  ///
  /// Returns the number of missing downloads after the restore, or null when
  /// the restore failed.
  Future<int?> _restoreData(Map<String, dynamic> data) async {
    try {
      final success = await _fileStorage.applyBackup(data);
      if (!success) {
        _emitResult(const RestoreFailure());
        return null;
      }
      await _fileStorage.setupPaths();
      await _downloadsManager.reInit();
      await _library.reInit();
      return _downloadsManager.missingDownloadCount;
    } catch (e, s) {
      AppLogger.error(
        'backup',
        'Restore reload failed',
        error: e,
        stackTrace: s,
      );
      _emitResult(const RestoreFailure());
      return null;
    }
  }

  Future<void> backup({required String action, required List items}) async {
    if (isClosed || _busy) return;
    _busy = true;
    _emitBusy(true);
    try {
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
        backup['data']['settings'] =
            GetIt.I<SettingsManager>().settingsForBackup;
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

      if (isClosed) return;
      if (action == 'Save') {
        final path = await _fileStorage.saveBackUp(backup);
        _emitResult(path.isEmpty ? const BackupFailure() : BackupSuccess(path));
      } else {
        final fileName = await _fileStorage.shareBackUp(backup);
        // A dismissed share sheet is not a failure.
        if (fileName != null) {
          _emitResult(BackupSuccess(fileName));
        }
      }
    } catch (e, s) {
      AppLogger.error(
        'backup',
        'Could not create backup',
        error: e,
        stackTrace: s,
      );
      _emitResult(const BackupFailure());
    } finally {
      _busy = false;
      _emitBusy(false);
    }
  }

  @override
  Future<void> close() {
    _settingsManager.removeListener(_listener);
    return super.close();
  }
}
