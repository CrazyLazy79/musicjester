part of '../bottom_modals.dart';

Widget _playlistActionTile(
  BuildContext context, {
  required IconData icon,
  required String title,
  required Future<String> Function(LibraryService library) action,
  String? confirm,
}) {
  return AdaptiveListTile(
    dense: true,
    leading: Icon(icon),
    title: Text(title),
    onTap: () async {
      if (confirm != null) {
        Navigator.pop(context);
        final ok = await Modals.showConfirmBottomModal(
          context,
          message: confirm,
          isDanger: true,
        );
        if (ok != true || !context.mounted) return;
      }
      final message = await action(context.read<LibraryService>());
      if (!context.mounted) return;
      if (confirm == null) Navigator.pop(context);
      BottomMessage.showText(context, message);
    },
  );
}

BottomModalLayout _favouritesBottomModal(BuildContext context, Map playlist) {
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        S.of(context).Favourites,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading: ColorIcon(
        icon: FluentIcons.heart_24_filled,
        boxColor: Theme.of(context).colorScheme.primaryContainer,
        iconColor: Theme.of(context).colorScheme.onPrimaryContainer,
        size: 30,
      ),
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Play_Next),
            leading: Icon(AdaptiveIcons.playlist_play),
            onTap: () async {
              Navigator.pop(context);
              await GetIt.I<MediaPlayer>().playNext(Map.from(playlist));
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Add_To_Queue),
            leading: Icon(AdaptiveIcons.queue_add),
            onTap: () async {
              Navigator.pop(context);
              await GetIt.I<MediaPlayer>().addToQueue(Map.from(playlist));
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Download),
            leading: Icon(AdaptiveIcons.download),
            onTap: () async {
              Navigator.pop(context);
              BottomMessage.showText(context, S.of(context).Download_Started);
              GetIt.I<DownloadManager>().downloadPlaylist(playlist);
            },
          ),
        ],
      ),
    ),
  );
}

BottomModalLayout _downloadBottomModal(BuildContext context) {
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        S.of(context).Downloads,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading: ColorIcon(
        icon: FluentIcons.cloud_arrow_down_24_filled,
        boxColor: Theme.of(context).colorScheme.primaryContainer,
        iconColor: Theme.of(context).colorScheme.onPrimaryContainer,
        size: 30,
      ),
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Downloading),
            leading: Icon(AdaptiveIcons.downloading),
            onTap: () async {
              context.push('/library/downloads/downloading');
              Navigator.pop(context);
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: const Text('Download storage'),
            leading: const Icon(Icons.sd_storage_outlined),
            onTap: () async {
              context.push('/library/downloads/storage');
              Navigator.pop(context);
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Restore_Missing_Songs),
            leading: Icon(AdaptiveIcons.sync),
            onTap: () async {
              Navigator.pop(context);
              BottomMessage.showText(
                context,
                S.of(context).Restoring_Missing_Songs,
              );
              GetIt.I<DownloadManager>().restoreDownloads();
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Delete_All_Songs),
            leading: Icon(AdaptiveIcons.delete),
            onTap: () async {
              bool shouldDelete = await Modals.showConfirmBottomModal(
                context,
                message: S.of(context).Confirm_Delete_All_Message,
                isDanger: true,
                doneText: S.of(context).Yes,
                cancelText: S.of(context).No,
              );
              if (shouldDelete) {
                if (context.mounted) {
                  Navigator.pop(context);
                  BottomMessage.showText(context, S.of(context).Deleting_Songs);
                }
                await GetIt.I<DownloadManager>().deleteAllSongs();
              }
            },
          ),
        ],
      ),
    ),
  );
}

BottomModalLayout _downloadDetailsBottomModal(
  BuildContext context,
  Map playlist,
) {
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        playlist['title'],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading:
          (playlist['songs']?.length > 0 &&
              playlist['id'] != DownloadManager.songsPlaylistId &&
              playlist['id'] != FavouritesManager.playlistId)
          ? (playlist['type'] == "ALBUM")
                ? PlaylistThumbnail(
                    playlist: [playlist['songs'][0]],
                    size: 50,
                    radius: 8,
                  )
                : PlaylistThumbnail(
                    playlist: playlist['songs'],
                    size: 50,
                    radius: 8,
                  )
          : Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                playlist['id'] == FavouritesManager.playlistId
                    ? AdaptiveIcons.heart_fill
                    : CupertinoIcons.music_note_list,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
      subtitle: playlist['subtitle'] != null
          ? Text(
              playlist['subtitle'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Play_Next),
            leading: Icon(AdaptiveIcons.playlist_play),
            onTap: () async {
              Navigator.pop(context);
              final plst = {
                ...playlist,
                'songs': GetIt.I<DownloadManager>().getDownloadedSongs(
                  playlist['id'],
                ),
              };
              await GetIt.I<MediaPlayer>().playNext(Map.from(plst));
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Add_To_Queue),
            leading: Icon(AdaptiveIcons.queue_add),
            onTap: () async {
              Navigator.pop(context);
              final plst = {
                ...playlist,
                'songs': GetIt.I<DownloadManager>().getDownloadedSongs(
                  playlist['id'],
                ),
              };
              await GetIt.I<MediaPlayer>().addToQueue(Map.from(plst));
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Restore_Missing_Songs),
            leading: Icon(Icons.restore),
            onTap: () async {
              Navigator.pop(context);
              BottomMessage.showText(
                context,
                S.of(context).Restoring_Missing_Songs,
              );
              GetIt.I<DownloadManager>().restoreDownloads(
                songs: playlist['songs'],
              );
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Delete_All_Songs),
            leading: Icon(AdaptiveIcons.delete),
            onTap: () async {
              Modals.showConfirmBottomModal(
                context,
                message: S.of(context).Confirm_Delete_All_Message,
                isDanger: true,
              ).then((bool confirm) async {
                if (confirm) {
                  if (context.mounted) {
                    Navigator.pop(context);

                    BottomMessage.showText(
                      context,
                      S.of(context).Deleting_Songs,
                    );
                  }
                  for (var song in playlist['songs']) {
                    await GetIt.I<DownloadManager>().deleteSong(
                      key: song['videoId'],
                      playlistId: playlist['id'],
                    );
                  }
                }
              });
            },
          ),
        ],
      ),
    ),
  );
}

BottomModalLayout _accentSelector(BuildContext context) {
  Color? accentColor = GetIt.I<SettingsManager>().accentColor;
  return BottomModalLayout(
    title: Center(child: Text('Select Color', style: mediumTextStyle(context))),
    actions: [
      AdaptiveButton(
        onPressed: () {
          Navigator.pop(context);
          GetIt.I<SettingsManager>().accentColor = null;
        },
        child: const Text('Reset'),
      ),
      AdaptiveFilledButton(
        child: Text(S.of(context).Done),
        onPressed: () => Navigator.pop(context),
      ),
    ],
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColorPicker(
          pickerColor: accentColor ?? Colors.white,
          onColorChanged: (color) {
            GetIt.I<SettingsManager>().accentColor = color;
          },
          labelTypes: const [],
          portraitOnly: true,
          colorPickerWidth: min(300, MediaQuery.of(context).size.width - 32),
          pickerAreaHeightPercent: 0.7,
          enableAlpha: false,
          displayThumbColor: false,
          paletteType: PaletteType.hueWheel,
        ),
      ],
    ),
  );
}

class BottomModalLayout extends StatelessWidget {
  const BottomModalLayout({
    required this.child,
    this.title,
    this.actions,
    super.key,
  });
  final Widget child;
  final Widget? title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.maxFinite,
      constraints: const BoxConstraints(maxWidth: 600),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(0),
          bottomRight: Radius.circular(0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 0,
                    ),
                    child: title!,
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: child,
                  ),
                ),
                if (actions != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: actions!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SelectionItem<T> {
  final String title;
  final IconData? icon;
  final T data;

  SelectionItem({required this.title, this.icon, required this.data});
}
