import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../generated/l10n.dart';
import '../../../services/file_storage.dart';
import '../../../utils/desktop_file_picker.dart';
import 'cubit/backup_storage_cubit.dart';

/// Shows the restore dialogs and pickers for [BackupStorageCubit].
class BackupRestorePromptsAdapter implements BackupRestorePrompts {
  BackupRestorePromptsAdapter(this.context);

  final BuildContext context;

  @override
  Future<String?> pickBackupFile() async {
    final file = await GetIt.I<FileStorage>().pickBackupFile(context);
    if (file == null) return null;
    return file.readAsString();
  }

  @override
  Future<bool> confirmRestore(Map<String, int> summary) async {
    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final strings = S.of(dialogContext);
        return AlertDialog(
          title: Text(strings.Restore_Confirm_Title),
          content: Text(
            '${strings.Backup_Contains}\n'
            '• ${summary['favourites']} ${strings.Favourites}\n'
            '• ${summary['playlists']} ${strings.Playlists}\n'
            '• ${summary['history']} ${strings.History}\n'
            '• ${summary['downloads']} ${strings.Downloads}\n'
            '• ${summary['settings']} ${strings.Settings}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.Cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.Restore),
            ),
          ],
        );
      },
    );
    if (!context.mounted) return false;
    return confirmed == true;
  }

  @override
  Future<bool> confirmFindDownloads(int missing) async {
    if (!context.mounted) return false;
    final findFiles = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final strings = S.of(dialogContext);
        return AlertDialog(
          title: Text(strings.Find_Downloaded_Files),
          content: Text(strings.Missing_Downloaded_Files_Message(missing)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.Skip),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.Choose_Folder),
            ),
          ],
        );
      },
    );
    if (!context.mounted) return false;
    return findFiles == true;
  }

  @override
  Future<String?> pickDownloadFolder({
    required String appFolder,
    required List<String> recentFolders,
  }) async {
    if (!context.mounted) return null;
    final folder = await pickDirectory(
      context,
      initialDirectory: appFolder.isEmpty ? null : appFolder,
      recentDirectories: recentFolders,
    );
    if (!context.mounted) return null;
    return folder;
  }

  @override
  void showNoMatchingDownloads() {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.of(context).No_Matching_Downloads)),
    );
  }

  @override
  Future<bool> confirmLinkFiles(int count) async {
    if (!context.mounted) return false;
    final link = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final strings = S.of(dialogContext);
        return AlertDialog(
          title: Text(strings.Link_Matching_Files),
          content: Text(strings.Found_Downloaded_Files_Message(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.Cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.Link_Files),
            ),
          ],
        );
      },
    );
    if (!context.mounted) return false;
    return link == true;
  }
}
