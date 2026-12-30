import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/playback_state.dart';

/// Shows saved playback queues and lets the user continue or delete one.
Future<void> showSavedPlaybackPicker(
  BuildContext context, {
  bool startup = false,
}) async {
  final player = GetIt.I<MediaPlayer>();
  final initial = startup
      ? player.pendingSavedPlaybacks
      : player.savedPlaybacks;
  if (initial.isEmpty) return;

  final result = await showDialog<Object?>(
    context: context,
    barrierDismissible: !startup,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final sessions = startup
              ? player.pendingSavedPlaybacks
              : player.savedPlaybacks;
          return AlertDialog(
            title: Text(startup ? 'Continue playback?' : 'Saved queues'),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final saved in List<SavedPlayback>.of(sessions))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(saved.title),
                        subtitle: Text('${saved.songs.length} tracks'),
                        onTap: () => Navigator.pop(dialogContext, saved),
                        trailing: IconButton(
                          tooltip: 'Delete saved queue',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await player.forgetSavedPlayback(saved);
                            final remaining = startup
                                ? player.pendingSavedPlaybacks
                                : player.savedPlaybacks;
                            if (remaining.isEmpty) {
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                              return;
                            }
                            setState(() {});
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              if (startup)
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'dismiss'),
                  child: const Text('Not now'),
                )
              else
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
            ],
          );
        },
      );
    },
  );

  if (result is SavedPlayback) {
    await player.resumeSavedPlayback(result);
  } else if (result == 'dismiss') {
    player.dismissSavedPlaybackPrompt();
  }
}
