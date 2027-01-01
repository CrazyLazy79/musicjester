part of '../bottom_modals.dart';

Widget _editPlaylistBottomModal(
  BuildContext context, {
  String? name,
  required String playlistId,
  required PlaylistIcon selectedIcon,
  required Function(PlaylistIcon) onIconChanged,
}) {
  return TextControllerBuilder(
    initialText: name,
    builder: (context, controller) {
      final bool blockInput = context.isKeyboardSpaceLimited;
      return BottomModalLayout(
        title: Center(
          child: Text(
            S.of(context).Edit_Playlist,
            style: mediumTextStyle(context),
          ),
        ),
        actions: [
          AdaptiveFilledButton(
            onPressed: () async {
              String text = controller.text;
              context
                  .read<LibraryService>()
                  .editPlaylist(
                    playlistId: playlistId,
                    iconId: selectedIcon.toId(),
                    title: text.trim().isNotEmpty ? text : null,
                  )
                  .then((String message) {
                    if (context.mounted) {
                      Navigator.pop(context);
                      BottomMessage.showText(context, message);
                    }
                  });
            },
            child: Text(S.of(context).Edit),
          ),
        ],
        child: Row(
          spacing: 10,
          children: [
            GestureDetector(
              onTap: () async {
                final icon = await Modals.showSelectPlaylistIconModal(context);
                if (icon != null) {
                  onIconChanged(icon);
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Theme.of(context).colorScheme.primaryContainer,
                    ),
                    child: PlaylistIconWidget(data: selectedIcon, size: 36),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Icon(
                        Icons.edit,
                        size: 15,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AdaptiveTextField(
                controller: controller,
                fillColor: Platform.isAndroid ? greyColor : null,
                hintText: S.of(context).Playlist_Name,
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
            ),
          ],
        ),
      );
    },
  );
}

BottomModalLayout _artistsBottomModal(
  BuildContext context,
  List<dynamic> artists, {
  bool shouldPop = false,
}) {
  return BottomModalLayout(
    title: Center(
      child: Text(S.of(context).Artists, style: mediumTextStyle(context)),
    ),
    child: SingleChildScrollView(
      child: Column(
        children: [
          ...artists.map(
            (artist) => AdaptiveListTile(
              dense: true,
              title: Text(
                artist['name'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: Icon(AdaptiveIcons.person),
              trailing: Icon(AdaptiveIcons.chevron_right),
              onTap: () {
                if (shouldPop) {
                  context.go(
                    '/browse',
                    extra: {
                      'endpoint': artist['endpoint'].cast<String, dynamic>(),
                    },
                  );
                } else {
                  Navigator.pop(context);
                  context.push(
                    '/browse',
                    extra: {
                      'endpoint': artist['endpoint'].cast<String, dynamic>(),
                    },
                  );
                }
              },
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _createPlaylistModal(
  BuildContext context,
  Map<dynamic, dynamic>? item,
  PlaylistIcon selectedIcon,
  Function(PlaylistIcon) onIconChanged,
) {
  return TextControllerBuilder(
    builder: (context, controller) {
      final bool blockInput = context.isKeyboardSpaceLimited;
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: BottomModalLayout(
          title: Text(
            S.of(context).Create_Playlist,
            style: mediumTextStyle(context),
          ),
          actions: [
            AdaptiveButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.of(context).Cancel),
            ),
            AdaptiveFilledButton(
              color: Theme.of(context).colorScheme.primary,
              onPressed: () async {
                final message = await context
                    .read<LibraryService>()
                    .createPlaylist(
                      controller.text,
                      selectedIcon.toId(),
                      item: item,
                    );
                if (!context.mounted) return;
                Navigator.pop(context);
                BottomMessage.showText(context, message);
              },
              child: Text(
                S.of(context).Create,
                style: TextStyle(
                  color: context.isDarkMode ? Colors.black : Colors.white,
                ),
              ),
            ),
          ],
          child: Row(
            spacing: 10,
            children: [
              GestureDetector(
                onTap: () async {
                  final icon = await Modals.showSelectPlaylistIconModal(
                    context,
                  );
                  if (icon != null) {
                    onIconChanged(icon);
                  }
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                      child: PlaylistIconWidget(data: selectedIcon, size: 36),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Icon(
                          Icons.edit,
                          size: 15,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AdaptiveTextField(
                  controller: controller,
                  fillColor: Platform.isAndroid ? greyColor : null,
                  hintText: S.of(context).Playlist_Name,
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
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _selectPlaylistIconModal(BuildContext context) {
  return BottomModalLayout(
    title: Text(
      S.of(context).Select_Playlist_Icon,
      style: mediumTextStyle(context),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        itemCount: PlaylistIcons.values.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
        ),
        itemBuilder: (context, index) {
          final icon = PlaylistIcons.values[index];
          return GestureDetector(
            onTap: () => Navigator.pop(context, icon),
            child: Center(child: PlaylistIconWidget(data: icon, size: 36)),
          );
        },
      ),
    ),
  );
}

Widget _importPlaylistModal(BuildContext context) =>
    const _ImportPlaylistSheet();

class _ImportPlaylistSheet extends StatefulWidget {
  const _ImportPlaylistSheet();

  @override
  State<_ImportPlaylistSheet> createState() => _ImportPlaylistSheetState();
}

class _ImportPlaylistSheetState extends State<_ImportPlaylistSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  String _progress = '';
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startImport() async {
    final link = _controller.text.trim();
    if (link.isEmpty) {
      setState(() => _error = 'Paste a playlist link first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = '';
    });
    try {
      final String message;
      if (spotifyPlaylistId(link) != null) {
        setState(() => _progress = 'Reading Spotify playlist...');
        final result = await GetIt.I<PlaylistImportService>()
            .importSpotifyPlaylist(
              link: link,
              ytMusic: GetIt.I<YTMusic>(),
              createPlaylist: (title, songs) => GetIt.I<LibraryService>()
                  .createPlaylistFromSongs(title, songs),
              onProgress: (done, total) {
                if (mounted) {
                  setState(() {
                    _progress =
                        'Finding songs on YouTube Music: $done of $total';
                  });
                }
              },
            );
        message = result.message;
      } else {
        setState(() => _progress = 'Reading YouTube Music playlist...');
        message = await GetIt.I<LibraryService>().importPlaylist(link);
      }
      if (!mounted) return;
      Navigator.pop(context);
      BottomMessage.showText(context, message);
    } on PlaylistImportException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _progress = '';
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _progress = '';
        _error =
            'Could not import this playlist. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool blockInput = context.isKeyboardSpaceLimited;
    return BottomModalLayout(
      title: Center(
        child: Text(
          S.of(context).Import_Playlist,
          style: mediumTextStyle(context),
        ),
      ),
      actions: [
        AdaptiveButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(S.of(context).Cancel),
        ),
        AdaptiveFilledButton(
          color: Theme.of(context).colorScheme.primary,
          onPressed: _busy ? null : _startImport,
          child: Text(
            S.of(context).Import,
            style: TextStyle(
              color: context.isDarkMode ? Colors.black : Colors.white,
            ),
          ),
        ),
      ],
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdaptiveTextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              hintText: 'Spotify or YouTube Music playlist link',
              prefix: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Icon(Icons.link),
              ),
              fillColor: Platform.isWindows ? null : greyColor,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 2,
                horizontal: 16,
              ),
              readOnly: blockInput || _busy,
              onTap: () {
                if (blockInput) {
                  FocusScope.of(context).unfocus();
                  BottomMessage.showText(context, S.of(context).Rotate_Device);
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Paste a public Spotify playlist link. Music Jester finds the same songs on YouTube Music and adds them to a new playlist. Spotify imports are limited to the first 50 songs in a playlist.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_progress.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_progress)),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

BottomModalLayout _addToPlaylist(BuildContext context, Map item) {
  return BottomModalLayout(
    title: AdaptiveListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        S.of(context).Add_To_Playlist,
        style: mediumTextStyle(context),
      ),
      trailing: AdaptiveIconButton(
        tooltip: 'Add to playlist',
        onPressed: () {
          Navigator.pop(context);
          Modals.showCreateplaylistModal(context, item: item);
        },
        icon: const Icon(Icons.playlist_add, size: 20),
      ),
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...context.read<LibraryService>().userPlaylists.map((key, playlist) {
            final rawSongs = playlist['songs'];
            final songs = rawSongs is List ? rawSongs : const [];
            final songsList = songs.whereType<Map>().toList(growable: false);
            final thumbnailUrl = _firstModalThumbnailUrl(
              playlist['thumbnails'],
            );
            return MapEntry(
              key,
              songsList.map((song) => song["videoId"]).contains(item["videoId"])
                  ? const SizedBox.shrink()
                  : AdaptiveListTile(
                      dense: true,
                      title: Text(playlist['title'] ?? ''),
                      leading:
                          playlist['isPredefined'] == true &&
                              thumbnailUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(
                                playlist['type'] == 'ARTIST' ? 50 : 3,
                              ),
                              child: CachedNetworkImage(
                                imageUrl: thumbnailUrl.replaceAll(
                                  'w540-h225',
                                  'w60-h60',
                                ),
                                height: 50,
                                width: 50,
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: PlaylistIconWidget(
                                data: PlaylistIcons.byId(playlist['iconId']),
                                size: 30,
                              ),
                            ),
                      onTap: () async {
                        await context
                            .read<LibraryService>()
                            .addToPlaylist(item: item, key: key)
                            .then((String message) {
                              if (context.mounted) {
                                Navigator.pop(context);
                                BottomMessage.showText(context, message);
                              }
                            });
                      },
                    ),
            );
          }).values,
        ],
      ),
    ),
  );
}
