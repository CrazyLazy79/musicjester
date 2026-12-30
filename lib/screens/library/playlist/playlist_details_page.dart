import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_swipe_action_cell/core/cell.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/song_tile.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/themes/text_styles.dart';

import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/utils/bottom_modals.dart';
import 'package:gyawun/utils/adaptive_widgets/appbar.dart';
import 'package:gyawun/utils/adaptive_widgets/scaffold.dart';
import 'package:gyawun/screens/library/playlist/cubit/playlist_details_cubit.dart';

class PlaylistDetailsPage extends StatelessWidget {
  const PlaylistDetailsPage({super.key, required this.playlistkey});

  final String playlistkey;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PlaylistDetailsCubit(playlistkey)..load(),
      child: BlocBuilder<PlaylistDetailsCubit, PlaylistDetailsState>(
        builder: (context, state) {
          return switch (state) {
            PlaylistDetailsLoading() => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            PlaylistDetailsError() => AdaptiveScaffold(
              appBar: AdaptiveAppBar(),
              body: Center(child: Text(S.of(context).Playlist_Not_Available)),
            ),
            PlaylistDetailsLoaded(:final playlist) => _PlaylistView(
              playlist: playlist,
              playlistKey: playlistkey,
            ),
          };
        },
      ),
    );
  }
}

class _PlaylistView extends StatelessWidget {
  const _PlaylistView({required this.playlist, required this.playlistKey});

  final Map playlist;
  final String playlistKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            ExpressiveAppBar(
              hasLeading: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(context).copyWith(fontSize: 16),
                  ),
                  SizedBox(height: 2),
                  Text(
                    S.of(context).nSongs(playlist['songs'].length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      context,
                    ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ];
        },
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(14),
                        minimumSize: const Size(56, 56),
                      ),
                      onPressed: () {
                        GetIt.I<MediaPlayer>().playAll(playlist['songs']);
                      },
                      child: Tooltip(
                        message: 'Play it',
                        child: const Icon(FluentIcons.play_24_filled, size: 28),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () {
                        final shuffled = List.from(playlist['songs']);
                        shuffled.shuffle();

                        GetIt.I<MediaPlayer>().playAll(shuffled);
                      },
                      icon: const Icon(FluentIcons.arrow_shuffle_24_filled),
                      label: const Text('Shuffle'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'More options',
                      enableFeedback: true,
                      onPressed: () {
                        Modals.showPlaylistBottomModal(context, {
                          ...playlist,
                          'playlistId': playlistKey,
                        });
                      },
                      icon: Icon(Icons.more_horiz),
                    ),
                  ],
                ),
              ),
            ),
            if (playlist['songs'].isNotEmpty)
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final song = playlist['songs'][index];

                  return Padding(
                    padding: const .symmetric(horizontal: 8, vertical: 4),
                    child: SwipeActionCell(
                      key: ObjectKey(song['videoId']),
                      backgroundColor: Colors.transparent,
                      trailingActions: [
                        SwipeAction(
                          title: S.of(context).Remove,
                          color: Colors.red,
                          onTap: (handler) async {
                            final confirm = await Modals.showConfirmBottomModal(
                              context,
                              message: S.of(context).Remove_Message,
                              isDanger: true,
                            );
                            if (confirm && context.mounted) {
                              await context
                                  .read<PlaylistDetailsCubit>()
                                  .removeSong(song);
                            } else {
                              handler(false);
                            }
                          },
                        ),
                      ],
                      child: SongTile(
                        song: song,
                        isFirst: index == 0,
                        isLast: index == playlist['songs'].length - 1,
                      ),
                    ),
                  );
                }, childCount: playlist['songs'].length),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }
}
