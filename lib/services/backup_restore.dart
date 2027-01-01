import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'app_logger.dart';
import 'backup_codec.dart';
import 'file_storage.dart';
import 'download_manager.dart';
import 'favourites_manager.dart';
import 'history_manager.dart';
import 'library.dart';
import 'settings_manager.dart';

/// Applies a decoded backup in one safe step and restores old data on failure.
class BackupRestoreService {
  final SettingsManager settings;
  final FavouritesManager favourites;
  final LibraryService library;
  final SongHistory history;
  final DownloadManager downloads;

  /// Test hook: runs after the downloads section is applied so a test can
  /// force a failure after earlier sections changed.
  @visibleForTesting
  final Future<void> Function()? debugAfterDownloads;

  const BackupRestoreService({
    required this.settings,
    required this.favourites,
    required this.library,
    required this.history,
    required this.downloads,
    this.debugAfterDownloads,
  });

  Future<bool> applyBackup(Map<String, dynamic> data) async {
    try {
      final storage = GetIt.I.isRegistered<FileStorage>()
          ? GetIt.I<FileStorage>()
          : null;
      final prepared = await prepareBackupForRestore(
        data,
        privateSettingsKeys: SettingsManager.privateBackupKeys,
        fileExists: (filePath) => File(filePath).exists(),
        isAllowedDownloadPath: (filePath) =>
            storage != null && storage.isPathInMusicFolder(filePath),
      );
      if (prepared == null) return false;

      final oldSettings = settings.backupSnapshot;
      final oldFavourites = favourites.snapshot;
      final oldPlaylists = Map<String, dynamic>.from(library.playlists);
      final oldHistory = history.all;
      final oldDownloads = downloads.downloads;
      var downloadsChanged = false;

      try {
        if (prepared.favourites != null) {
          await favourites.setFavourites(prepared.favourites!);
        }
        if (prepared.playlists != null) {
          await library.replacePlaylists(prepared.playlists!);
        }
        if (prepared.history != null) {
          await history.setHistory(prepared.history!);
        }
        if (prepared.settings != null) {
          await settings.replacePublicSettings(prepared.settings!);
        }
        if (prepared.downloads != null) {
          downloadsChanged = true;
          await downloads.setDownloads(prepared.downloads!);
          await debugAfterDownloads?.call();
        }
      } catch (e) {
        await _rollbackBackup(
          settings: settings,
          settingsSnapshot: oldSettings,
          favourites: favourites,
          favouritesSnapshot: oldFavourites,
          library: library,
          playlistsSnapshot: oldPlaylists,
          history: history,
          historySnapshot: oldHistory,
          downloads: downloads,
          downloadsSnapshot: oldDownloads,
          downloadsChanged: downloadsChanged,
        );
        rethrow;
      }

      if (prepared.downloads != null) {
        await downloads.cleanupUnusedDownloadFiles(
          oldDownloads: oldDownloads,
          newDownloads: prepared.downloads!,
        );
      }
      return true;
    } catch (e, s) {
      // A broken, unreadable or unexpected backup file must not crash restore.
      AppLogger.error('backup', 'Restore failed', error: e, stackTrace: s);
      return false;
    }
  }

  Future<void> _rollbackBackup({
    required SettingsManager settings,
    required Map<String, dynamic> settingsSnapshot,
    required FavouritesManager favourites,
    required Map favouritesSnapshot,
    required LibraryService library,
    required Map<String, dynamic> playlistsSnapshot,
    required SongHistory history,
    required Map historySnapshot,
    required DownloadManager downloads,
    required Map downloadsSnapshot,
    required bool downloadsChanged,
  }) async {
    Future<void> step(String name, Future<void> Function() run) async {
      try {
        await run();
      } catch (e, s) {
        AppLogger.error(
          'backup',
          'Could not roll back $name after a failed restore',
          error: e,
          stackTrace: s,
        );
      }
    }

    await step(
      'favourites',
      () => favourites.restoreSnapshot(favouritesSnapshot),
    );
    await step('playlists', () => library.replacePlaylists(playlistsSnapshot));
    await step('history', () => history.restoreSnapshot(historySnapshot));
    await step(
      'settings',
      () => settings.restoreBackupSnapshot(settingsSnapshot),
    );
    if (downloadsChanged) {
      await step('downloads', () async {
        await downloads.restoreDownloadsSnapshot(downloadsSnapshot);
        // Restored records may say DOWNLOADING or QUEUED, but the restore
        // stopped those workers. Normalize them so they are not stuck.
        await downloads.reInit();
      });
    }
  }
}
