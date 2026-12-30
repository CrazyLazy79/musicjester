import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/desktop_window_service.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:provider/provider.dart';

class BottomPlayer extends StatelessWidget {
  const BottomPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaPlayer = GetIt.I<MediaPlayer>();
    final isDark = theme.brightness == Brightness.dark;
    final barColor = isDark ? Colors.black : theme.colorScheme.surface;
    return StreamBuilder(
      stream: mediaPlayer.currentTrackStream,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final currentSong = data?.currentItem;
        if (currentSong == null) {
          return const SizedBox();
        }
        final title = currentSong.title;
        final subtitle =
            currentSong.artist ?? currentSong.extras?['subtitle'] as String?;
        final compact = MediaQuery.sizeOf(context).width < 620;
        final artwork = ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SongThumbnail(
            song: currentSong.extras!,
            dp: MediaQuery.of(context).devicePixelRatio,
            height: 48,
            width: 48,
            fit: BoxFit.cover,
          ),
        );
        final songInfo = Row(
          children: [
            artwork,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
        final playPause = ValueListenableBuilder(
          valueListenable: mediaPlayer.buttonState,
          builder: (context, buttonState, child) {
            if (buttonState == ButtonState.loading) {
              return Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white : Colors.black,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                ),
              );
            }
            return IconButton(
              tooltip: buttonState == ButtonState.playing
                  ? S.of(context).Pause
                  : S.of(context).Play,
              onPressed: () {
                final player = mediaPlayer.player;
                player.playing ? player.pause() : player.play();
              },
              style: IconButton.styleFrom(
                backgroundColor: isDark ? Colors.white : Colors.black,
                foregroundColor: isDark ? Colors.black : Colors.white,
                minimumSize: const Size(34, 34),
                maximumSize: const Size(34, 34),
                padding: EdgeInsets.zero,
              ),
              iconSize: 22,
              icon: Icon(
                buttonState == ButtonState.playing
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
            );
          },
        );
        final next = StreamBuilder(
          stream: context.watch<MediaPlayer>().player.sequenceStateStream,
          builder: (context, snapshot) {
            if (!context.watch<MediaPlayer>().player.hasNext) {
              return const SizedBox.shrink();
            }
            return IconButton(
              tooltip: S.of(context).Next,
              onPressed: () => mediaPlayer.player.seekToNext(),
              icon: const Icon(Icons.skip_next_rounded, size: 26),
            );
          },
        );
        final previous = IconButton(
          tooltip: S.of(context).Previous,
          onPressed: () => mediaPlayer.player.seekToPrevious(),
          icon: const Icon(Icons.skip_previous_rounded, size: 26),
        );
        final progress = ValueListenableBuilder(
          valueListenable: mediaPlayer.progressBarState,
          builder: (context, value, child) {
            final total = value.total.inMilliseconds;
            final current = total > 0
                ? value.current.inMilliseconds.clamp(0, total)
                : 0;
            return SizedBox(
              height: 2,
              child: LinearProgressIndicator(
                value: total > 0 ? current / total : 0,
                backgroundColor: theme.colorScheme.onSurface.withValues(
                  alpha: 0.12,
                ),
                color: theme.colorScheme.primary,
              ),
            );
          },
        );
        final miniButton = ValueListenableBuilder<bool>(
          valueListenable: DesktopWindowService.instance.miniMode,
          builder: (context, mini, child) {
            if (!DesktopWindowService.instance.supported) {
              return const SizedBox.shrink();
            }
            return IconButton(
              key: const ValueKey('mini-player-toggle'),
              tooltip: mini
                  ? S.of(context).Exit_Mini_Player
                  : S.of(context).Mini_Player,
              onPressed: DesktopWindowService.instance.toggleMiniMode,
              icon: Icon(
                mini
                    ? Icons.picture_in_picture_alt
                    : Icons.picture_in_picture_alt_outlined,
                size: 22,
              ),
            );
          },
        );
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final extraHeight = (textScale - 1).clamp(0.0, 2.0) * 22;
        final barHeight = (compact ? 64.0 : 72.0) + extraHeight;
        return Material(
          color: barColor,
          child: SafeArea(
            top: false,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/player'),
              child: Dismissible(
                key: Key('bottomplayer${currentSong.id}'),
                direction: DismissDirection.down,
                confirmDismiss: (direction) async {
                  await mediaPlayer.stop();
                  return true;
                },
                child: Dismissible(
                  key: Key(currentSong.id),
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.startToEnd) {
                      await mediaPlayer.player.seekToPrevious();
                    } else {
                      await mediaPlayer.player.seekToNext();
                    }
                    return Future.value(false);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      progress,
                      SizedBox(
                        height: barHeight,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 12 : 16,
                          ),
                          child: compact
                              ? Row(
                                  children: [
                                    Expanded(child: songInfo),
                                    const SizedBox(width: 8),
                                    playPause,
                                    next,
                                    miniButton,
                                  ],
                                )
                              : Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 340,
                                              ),
                                              child: songInfo,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: S.of(context).Now_Playing,
                                          onPressed: () =>
                                              context.push('/player'),
                                          icon: const Icon(
                                            Icons.queue_music_rounded,
                                          ),
                                        ),
                                        miniButton,
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        previous,
                                        const SizedBox(width: 4),
                                        playPause,
                                        const SizedBox(width: 4),
                                        next,
                                      ],
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
