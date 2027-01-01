import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:gyawun/utils/adaptive_widgets/icons.dart';

import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/utils/bottom_modals.dart';
import 'package:gyawun/utils/playlist_thumbnail.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/screens/library/downloads/cubit/downloads_cubit.dart';

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DownloadsCubit()..load(),
      child: Scaffold(
        body: BlocBuilder<DownloadsCubit, DownloadsState>(
          builder: (context, state) {
            return switch (state) {
              DownloadsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              DownloadsError(:final message) => Center(child: Text(message)),
              DownloadsLoaded(:final playlists) => _DownloadsBody(
                playlists: playlists,
              ),
            };
          },
        ),
      ),
    );
  }
}

class _DownloadsBody extends StatelessWidget {
  const _DownloadsBody({required this.playlists});

  final Map playlists;

  @override
  Widget build(BuildContext context) {
    List<MapEntry> sortedEntries = playlists.entries.toList();

    sortedEntries.sort((a, b) {
      if (a.key == DownloadManager.songsPlaylistId) return -1;
      if (b.key == DownloadManager.songsPlaylistId) return 1;
      if (a.key == FavouritesManager.playlistId) return -1;
      if (b.key == FavouritesManager.playlistId) return 1;
      return a.value['title'].compareTo(b.value['title']);
    });

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          ExpressiveAppBar(
            title: S.of(context).Downloads,
            hasLeading: true,
            actions: [
              IconButton(
                onPressed: () {
                  Modals.showDownloadBottomModal(context);
                },
                icon: const Icon(Icons.more_vert, size: 25),
              ),
            ],
          ),
          const SliverToBoxAdapter(child: _DownloadStorageSummary()),
        ];
      },
      body: Padding(
        padding: const .symmetric(vertical: 4, horizontal: 16),
        child: ExpressiveListGroup(
          children: [
            ...sortedEntries.map((entry) {
              final playlist = entry.value;
              return ExpressiveListTile(
                title: playlist['id'] == DownloadManager.songsPlaylistId
                    ? Text(S.of(context).Songs)
                    : playlist['id'] == FavouritesManager.playlistId
                    ? Text(S.of(context).Favourites)
                    : Text(playlist['title']),
                leading: _leading(context, playlist),
                subtitle: Text(S.of(context).nSongs(playlist['songs'].length)),
                trailing: const Icon(FluentIcons.chevron_right_24_filled),
                onTap: () {
                  context.push(
                    '/library/downloads/download_playlist',
                    extra: {'playlistId': playlist['id']},
                  );
                },
                onLongPress: () {
                  Modals.showDownloadDetailsBottomModal(context, playlist);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _leading(BuildContext context, Map playlist) {
    if (playlist['id'] == DownloadManager.songsPlaylistId ||
        playlist['id'] == FavouritesManager.playlistId) {
      return Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          playlist['id'] == DownloadManager.songsPlaylistId
              ? CupertinoIcons.music_note_list
              : AdaptiveIcons.heart_fill,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      );
    }

    final rawSongs = playlist['songs'];
    final songs = rawSongs is List
        ? rawSongs.whereType<Map>().toList(growable: false)
        : const <Map>[];
    if (songs.isEmpty) {
      return Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          CupertinoIcons.music_note_list,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      );
    }
    if (playlist['type'] == 'ALBUM') {
      return PlaylistThumbnail(playlist: [songs[0]], size: 40);
    }

    return PlaylistThumbnail(playlist: songs, size: 40);
  }
}

class _DownloadStorageSummary extends StatefulWidget {
  const _DownloadStorageSummary();

  @override
  State<_DownloadStorageSummary> createState() =>
      _DownloadStorageSummaryState();
}

class _DownloadStorageSummaryState extends State<_DownloadStorageSummary> {
  final DownloadManager _downloads = GetIt.I<DownloadManager>();
  late Future<int> _sizeFuture;

  @override
  void initState() {
    super.initState();
    _sizeFuture = _downloads.totalDownloadedBytes();
    _downloads.downloadsNotifier.addListener(_refresh);
  }

  @override
  void dispose() {
    _downloads.downloadsNotifier.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _sizeFuture = _downloads.totalDownloadedBytes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = _downloads.downloadsNotifier.value
        .whereType<Map>()
        .where((song) => song['status'] == 'DOWNLOADED')
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          key: const ValueKey('downloads-storage-summary'),
          leading: const Icon(Icons.sd_storage_outlined),
          title: const Text('Download storage'),
          subtitle: FutureBuilder<int>(
            future: _sizeFuture,
            builder: (context, snapshot) {
              final size = snapshot.data;
              final label = size == null
                  ? 'Calculating...'
                  : '${formatDownloadSize(size)} • '
                        '$count ${count == 1 ? 'song' : 'songs'}';
              return Text(label);
            },
          ),
          trailing: const Icon(FluentIcons.chevron_right_24_filled),
          onTap: () => context.push('/library/downloads/storage'),
        ),
      ),
    );
  }
}
