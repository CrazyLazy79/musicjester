import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../generated/l10n.dart';
import '../services/app_logger.dart';
import '../services/bottom_message.dart';
import '../services/download_manager.dart';

/// Starts downloads and tells the user when a copy already exists.
class DownloadActions {
  DownloadActions._();

  static String _duplicateText(S s, DownloadDuplicate duplicate) {
    return switch (duplicate.kind) {
      DownloadDuplicateKind.downloads => s.Already_In_Downloads(duplicate.path),
      DownloadDuplicateKind.localFiles => s.Already_In_Local_Files(
        duplicate.path,
      ),
      DownloadDuplicateKind.downloading => s.Already_Downloading,
    };
  }

  static String duplicateMessage(
    BuildContext context,
    DownloadDuplicate duplicate,
  ) {
    return _duplicateText(S.of(context), duplicate);
  }

  static void showNoticeOn(
    ScaffoldMessengerState? messenger,
    BuildContext? context,
    String text,
  ) {
    if (messenger != null && messenger.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 5)),
      );
      return;
    }
    if (context != null && context.mounted) {
      BottomMessage.showText(
        context,
        text,
        duration: const Duration(seconds: 5),
      );
    }
  }

  /// Starts one song download.
  ///
  /// Set [showStarted] to keep the old "Download started..." toast.
  static void startSong(
    BuildContext context,
    Map song, {
    bool showStarted = false,
  }) {
    final copy = Map<String, dynamic>.from(song);
    final manager = GetIt.I<DownloadManager>();
    final duplicate = manager.findDuplicate(copy);
    if (duplicate != null) {
      showNoticeOn(
        ScaffoldMessenger.maybeOf(context),
        context,
        duplicateMessage(context, duplicate),
      );
      return;
    }
    if (showStarted) {
      BottomMessage.showText(context, S.of(context).Download_Started);
    }
    unawaited(manager.downloadSong(copy));
  }

  /// Starts a playlist download and reports skipped existing songs.
  static Future<void> startPlaylist(BuildContext context, Map playlist) async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final manager = GetIt.I<DownloadManager>();
    final copy = Map<String, dynamic>.from(playlist);
    Navigator.of(context).pop();
    final DownloadPlaylistResult result;
    try {
      result = await manager.downloadPlaylist(copy);
    } catch (e, stackTrace) {
      AppLogger.error(
        'download',
        'Could not start the playlist download',
        error: e,
        stackTrace: stackTrace,
      );
      showNoticeOn(messenger, null, s.Health_Reason_Download_Failed);
      return;
    }
    if (result.started == 0 && result.skipped.isEmpty) {
      showNoticeOn(messenger, null, s.Songs_Found(0));
      return;
    }
    if (result.skipped.isEmpty) {
      if (result.started > 0) {
        showNoticeOn(messenger, null, s.Download_Started);
      }
      return;
    }
    final header = result.started == 0
        ? s.No_New_Downloads_Already_Owned(result.skipped.length)
        : s.Download_Started_Already_Owned(result.skipped.length);
    final locations = result.skipped
        .take(3)
        .map((duplicate) => _duplicateText(s, duplicate))
        .join('\n');
    final more = result.skipped.length > 3
        ? '\n+${result.skipped.length - 3}'
        : '';
    showNoticeOn(messenger, null, '$header\n$locations$more');
  }
}
