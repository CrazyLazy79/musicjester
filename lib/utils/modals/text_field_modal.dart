part of '../bottom_modals.dart';

String? _firstModalThumbnailUrl(dynamic thumbnails) {
  if (thumbnails is! List) return null;
  for (final thumbnail in thumbnails) {
    if (thumbnail is! Map) continue;
    final url = thumbnail['url'];
    if (url is String && url.isNotEmpty) return url;
  }
  return null;
}

Widget _textFieldBottomModal(
  BuildContext context, {
  String? title,
  String? hintText,
  String? doneText,
}) {
  final bool blockInput = context.isKeyboardSpaceLimited;
  return TextControllerBuilder(
    builder: (context, controller) {
      return BottomModalLayout(
        title: (title != null)
            ? Center(child: Text(title, style: mediumTextStyle(context)))
            : null,
        actions: [
          AdaptiveFilledButton(
            onPressed: () async {
              Navigator.pop(context, controller.text);
            },
            child: Text(doneText ?? S.of(context).Done),
          ),
        ],
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    AdaptiveTextField(
                      controller: controller,
                      fillColor: greyColor,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 2,
                        horizontal: 16,
                      ),
                      hintText: hintText,
                      prefix: const Icon(Icons.title),
                      readOnly: blockInput,
                      onTap: () {
                        if (blockInput) {
                          FocusScope.of(context).unfocus();
                          BottomMessage.showText(
                            context,
                            S.of(context).Rotate_Device,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

BottomModalLayout _playerOptionsModal(BuildContext context, Map song) {
  return BottomModalLayout(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            children: [
              StreamBuilder(
                stream: GetIt.I<MediaPlayer>().player.volumeStream,
                builder: (context, progress) {
                  return AdaptiveListTile(
                    dense: true,
                    leading: Icon(
                      AdaptiveIcons.volume(
                        (progress.hasData && progress.data != null)
                            ? progress.data!
                            : GetIt.I<MediaPlayer>().player.volume,
                      ),
                    ),
                    title: AdaptiveSlider(
                      label:
                          (((progress.hasData && progress.data != null)
                                      ? progress.data!
                                      : GetIt.I<MediaPlayer>().player.volume) *
                                  100)
                              .toStringAsFixed(1),
                      value: (progress.hasData && progress.data != null)
                          ? progress.data!
                          : GetIt.I<MediaPlayer>().player.volume,
                      onChanged: (volume) {
                        GetIt.I<MediaPlayer>().player.setVolume(volume);
                      },
                    ),
                  );
                },
              ),
              StreamBuilder(
                stream: GetIt.I<MediaPlayer>().player.speedStream,
                builder: (context, progress) {
                  return AdaptiveListTile(
                    dense: true,
                    leading: const Icon(Icons.speed),
                    title: AdaptiveSlider(
                      max: 2,
                      min: 0.25,
                      divisions: 7,
                      label:
                          ((progress.hasData && progress.data != null)
                                  ? progress.data!
                                  : GetIt.I<MediaPlayer>().player.speed)
                              .toString(),
                      value: (progress.hasData && progress.data != null)
                          ? progress.data!
                          : GetIt.I<MediaPlayer>().player.speed,
                      onChanged: (speed) {
                        GetIt.I<MediaPlayer>().setPlaybackSpeed(speed);
                      },
                    ),
                  );
                },
              ),
            ],
          ),
          if (Platform.isAndroid)
            AdaptiveListTile(
              dense: true,
              title: Text(S.of(context).Equalizer),
              leading: Icon(AdaptiveIcons.equalizer),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const EqualizerPage(),
                  ),
                );
              },
              trailing: Icon(Icons.chevron_right),
            ),
          if (song['artists'] != null &&
              _firstModalThumbnailUrl(song['thumbnails']) != null)
            AdaptiveListTile(
              dense: true,
              title: Text(S.of(context).Artists),
              leading: Icon(AdaptiveIcons.people),
              trailing: Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Modals.showArtistsBottomModal(
                  context,
                  song['artists'],
                  leading: _firstModalThumbnailUrl(song['thumbnails']),
                  shouldPop: true,
                );
              },
            ),
          if (song['album'] != null)
            AdaptiveListTile(
              dense: true,
              title: Text(
                S.of(context).Album,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: Icon(AdaptiveIcons.album),
              trailing: Icon(Icons.chevron_right),
              onTap: () {
                context.go(
                  '/browse',
                  extra: {
                    'endpoint': song['album']['endpoint']
                        .cast<String, dynamic>(),
                  },
                );
              },
            ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Add_To_Playlist),
            leading: Icon(AdaptiveIcons.library_add),
            onTap: () {
              Navigator.pop(context);
              Modals.addToPlaylist(context, song);
            },
          ),
          AdaptiveListTile(
            dense: true,
            leading: Icon(AdaptiveIcons.timer),
            title: Text(S.of(context).Sleep_Timer),
            onTap: () {
              showDurationPicker(
                context: context,
                initialTime: const Duration(minutes: 30),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AdaptiveTheme.of(context).inactiveBackgroundColor,
                ),
              ).then((duration) {
                if (duration != null) {
                  if (context.mounted) {
                    context.read<MediaPlayer>().setTimer(duration);
                  }
                }
              });
            },
            trailing: ValueListenableBuilder(
              valueListenable: GetIt.I<MediaPlayer>().timerDuration,
              builder: (context, value, child) {
                return value == null
                    ? const SizedBox.shrink()
                    : TextButton.icon(
                        onPressed: () {
                          GetIt.I<MediaPlayer>().cancelTimer();
                        },
                        label: Text(formatDuration(value)),
                        icon: const Icon(CupertinoIcons.clear),
                        iconAlignment: IconAlignment.end,
                      );
              },
            ),
          ),
          if (VlcPlayerService.isSupported &&
              VlcPlayerService.isInstalled &&
              songSourceOf(song).supportsVlc)
            AdaptiveListTile(
              dense: true,
              title: const Text('Play in VLC'),
              leading: const Icon(Icons.play_circle_outline),
              onTap: () => _playInVlc(context, song),
            ),
          if (songSourceOf(song).supportsShare)
            AdaptiveListTile(
              dense: true,
              title: const Text('Share'),
              leading: Icon(AdaptiveIcons.share),
              onTap: () {
                Navigator.pop(context);
                _shareUri(
                  'https://music.youtube.com/watch?v=${song['videoId']}',
                );
              },
            ),
        ],
      ),
    ),
  );
}

BottomModalLayout _showSelection(
  BuildContext context,
  List<SelectionItem> items,
) {
  return BottomModalLayout(
    title: Center(child: Text("Select", style: mediumTextStyle(context))),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...items.map(
            (item) => AdaptiveListTile(
              dense: true,
              title: Text(item.title),
              onTap: () {
                Navigator.pop(context, item.data);
              },
            ),
          ),
        ],
      ),
    ),
  );
}

BottomModalLayout _songBottomModal(BuildContext context, Map song) {
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(song['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SongThumbnail(
          song: song,
          height: 50,
          width: song['type'] == 'VIDEO' ? 80 : 50,
          fit: BoxFit.cover,
        ),
      ),
      subtitle: song['subtitle'] != null
          ? Text(song['subtitle'], maxLines: 1, overflow: TextOverflow.ellipsis)
          : null,
      trailing: IconButton(
        tooltip: 'Share',
        onPressed: () =>
            _shareUri('https://music.youtube.com/watch?v=${song['videoId']}'),
        icon: const Icon(CupertinoIcons.share),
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
              await GetIt.I<MediaPlayer>().playNext(Map.from(song));
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Add_To_Queue),
            leading: Icon(AdaptiveIcons.queue_add),
            onTap: () async {
              Navigator.pop(context);
              await GetIt.I<MediaPlayer>().addToQueue(Map.from(song));
            },
          ),
          if (VlcPlayerService.isSupported && VlcPlayerService.isInstalled)
            AdaptiveListTile(
              dense: true,
              title: const Text('Play in VLC'),
              leading: const Icon(Icons.play_circle_outline),
              onTap: () => _playInVlc(context, song),
            ),
          ListenableBuilder(
            listenable: GetIt.I<FavouritesManager>().listenable,
            builder: (context, child) {
              bool isFavorite = GetIt.I<FavouritesManager>().isFavourite(song);
              return AdaptiveListTile(
                dense: true,
                title: Text(
                  !isFavorite
                      ? S.of(context).Add_To_Favourites
                      : S.of(context).Remove_From_Favourites,
                ),
                leading: Icon(
                  !isFavorite ? AdaptiveIcons.heart : AdaptiveIcons.heart_fill,
                ),
                onTap: () async {
                  Navigator.pop(context);
                  GetIt.I<FavouritesManager>().addOrRemove(song);
                },
              );
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Download),
            leading: Icon(AdaptiveIcons.download),
            onTap: () {
              Navigator.pop(context);
              BottomMessage.showText(context, S.of(context).Download_Started);
              GetIt.I<DownloadManager>().downloadSong(song);
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Add_To_Playlist),
            leading: Icon(AdaptiveIcons.library_add),
            onTap: () {
              Navigator.pop(context);
              Modals.addToPlaylist(context, song);
            },
          ),
          AdaptiveListTile(
            dense: true,
            title: Text(S.of(context).Start_Radio),
            leading: Icon(AdaptiveIcons.radio),
            onTap: () {
              Navigator.pop(context);
              GetIt.I<MediaPlayer>().startRelated(Map.from(song), radio: true);
            },
          ),
          if (song['artists'] != null &&
              _firstModalThumbnailUrl(song['thumbnails']) != null)
            AdaptiveListTile(
              dense: true,
              title: Text(S.of(context).Artists),
              leading: Icon(AdaptiveIcons.people),
              trailing: Icon(AdaptiveIcons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Modals.showArtistsBottomModal(
                  context,
                  song['artists'],
                  leading: _firstModalThumbnailUrl(song['thumbnails']),
                );
              },
            ),
          if (song['album'] != null)
            AdaptiveListTile(
              dense: true,
              title: Text(
                S.of(context).Album,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: Icon(AdaptiveIcons.album),
              trailing: Icon(AdaptiveIcons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                context.push(
                  '/browse',
                  extra: {
                    'endpoint': song['album']['endpoint']
                        .cast<String, dynamic>(),
                  },
                );
              },
            ),
        ],
      ),
    ),
  );
}

BottomModalLayout _playlistBottomModal(BuildContext context, Map playlist) {
  final thumbnailUrl = _firstModalThumbnailUrl(playlist['thumbnails']);
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        playlist['title'],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading: (playlist['isPredefined'] != false && thumbnailUrl != null)
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                playlist['type'] == 'ARTIST' ? 30 : 8,
              ),
              child: CachedNetworkImage(
                imageUrl: thumbnailUrl.replaceAll('w540-h225', 'w60-h60'),
                height: 40,
                width: 40,
              ),
            )
          : Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: PlaylistIconWidget(
                data: PlaylistIcons.byId(playlist['iconId']),
                size: 30,
              ),
            ),
      subtitle: playlist['subtitle'] != null
          ? Text(
              playlist['subtitle'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: playlist['isPredefined'] != false
          ? IconButton(
              tooltip: 'Share',
              onPressed: () => _shareUri(
                playlist['type'] == 'ARTIST'
                    ? 'https://music.youtube.com/channel/${playlist['endpoint']['browseId']}'
                    : 'https://music.youtube.com/playlist?list=${playlist['playlistId']}',
              ),
              icon: const Icon(CupertinoIcons.share),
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
          if (playlist['isPredefined'] == false) ...[
            AdaptiveListTile(
              dense: true,
              leading: const Icon(Icons.edit),
              title: Text(S.of(context).Edit),
              onTap: () {
                Navigator.pop(context);
                Modals.showEditPlaylistBottomModal(
                  context,
                  playlistId: playlist['playlistId'],
                  name: playlist['title'],
                  iconId: playlist['iconId'],
                );
              },
            ),
            _playlistActionTile(
              context,
              icon: Icons.sort_by_alpha,
              title: 'Sort A to Z',
              action: (library) => library.sortPlaylist(playlist['playlistId']),
            ),
            _playlistActionTile(
              context,
              icon: Icons.person,
              title: 'Sort by artist',
              action: (library) =>
                  library.sortPlaylist(playlist['playlistId'], by: 'artist'),
            ),
            _playlistActionTile(
              context,
              icon: Icons.copy,
              title: 'Duplicate playlist',
              action: (library) =>
                  library.duplicatePlaylist(playlist['playlistId']),
            ),
            _playlistActionTile(
              context,
              icon: Icons.clear_all,
              title: 'Clear playlist',
              confirm: 'Remove all songs from this playlist?',
              action: (library) =>
                  library.clearPlaylist(playlist['playlistId']),
            ),
          ],
          AdaptiveListTile(
            dense: true,
            title: Text(
              context.watch<LibraryService>().getPlaylist(
                        playlist['playlistId'] ??
                            playlist['endpoint']['browseId'],
                      ) ==
                      null
                  ? S.of(context).Add_To_Library
                  : S.of(context).Remove_From_Library,
            ),
            leading: Icon(
              context.watch<LibraryService>().getPlaylist(
                        playlist['playlistId'] ??
                            playlist['endpoint']['browseId'],
                      ) ==
                      null
                  ? AdaptiveIcons.library_add
                  : AdaptiveIcons.library_add_check,
            ),
            onTap: () async {
              if (context.read<LibraryService>().getPlaylist(
                    playlist['playlistId'],
                  ) ==
                  null) {
                final String message = await GetIt.I<LibraryService>()
                    .addToOrRemoveFromLibrary(playlist);
                if (!context.mounted) return;
                BottomMessage.showText(context, message);
              } else {
                final bool confirm = await Modals.showConfirmBottomModal(
                  context,
                  message: S.of(context).Delete_Item_Message,
                  isDanger: true,
                );
                if (confirm != true) return;
                final String message = await GetIt.I<LibraryService>()
                    .addToOrRemoveFromLibrary(playlist);
                if (!context.mounted) return;
                BottomMessage.showText(context, message);
              }
              Navigator.pop(context);
            },
          ),
          if (playlist['playlistId'] != null && playlist['type'] == 'ARTIST')
            AdaptiveListTile(
              dense: true,
              title: Text(S.of(context).Start_Radio),
              leading: Icon(AdaptiveIcons.radio),
              onTap: () async {
                Navigator.pop(context);
                BottomMessage.showText(
                  context,
                  S.of(context).Songs_Will_Start_Playing_Soon,
                );
                await GetIt.I<MediaPlayer>().startRelated(
                  Map.from(playlist),
                  radio: true,
                  isArtist: playlist['type'] == 'ARTIST',
                );
              },
            ),
          if (playlist['artists'] != null && playlist['artists'].isNotEmpty)
            AdaptiveListTile(
              dense: true,
              title: Text(S.of(context).Artists),
              leading: Icon(AdaptiveIcons.people),
              trailing: Icon(AdaptiveIcons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Modals.showArtistsBottomModal(
                  context,
                  playlist['artists'],
                  leading: _firstModalThumbnailUrl(playlist['thumbnails']),
                );
              },
            ),
          if (playlist['album'] != null)
            AdaptiveListTile(
              dense: true,
              title: Text(
                S.of(context).Album,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: Icon(AdaptiveIcons.album),
              trailing: Icon(AdaptiveIcons.chevron_right),
              onTap: () => context.push(
                '/browse',
                extra: {'endpoint': playlist['album']['endpoint']},
              ),
            ),
        ],
      ),
    ),
  );
}
