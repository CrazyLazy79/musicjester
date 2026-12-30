import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/desktop_window_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:just_audio_background/just_audio_background.dart';

/// Keeps the normal app mounted in mini mode and shows the compact player.
///
/// The child stays in the widget tree so screen state, such as search text
/// and scroll positions, survives entering and leaving mini mode.
class MiniPlayerHost extends StatelessWidget {
  const MiniPlayerHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: DesktopWindowService.instance.miniMode,
      builder: (context, miniMode, _) {
        final showMini = miniMode && DesktopWindowService.instance.supported;
        return Stack(
          fit: StackFit.expand,
          children: [
            Offstage(
              offstage: showMini,
              child: TickerMode(enabled: !showMini, child: child),
            ),
            if (showMini) const Positioned.fill(child: DesktopMiniPlayer()),
          ],
        );
      },
    );
  }
}

/// Compact player shown when the desktop window is in mini mode.
class DesktopMiniPlayer extends StatelessWidget {
  const DesktopMiniPlayer({super.key});

  String _formatDuration(Duration value) {
    final total = value.isNegative ? 0 : value.inSeconds;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    String two(int number) => number.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:${two(minutes)}:${two(seconds)}';
    return '${two(minutes)}:${two(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaPlayer = GetIt.I<MediaPlayer>();
    return ValueListenableBuilder<MediaItem?>(
      valueListenable: mediaPlayer.currentSongNotifier,
      builder: (context, currentSong, _) {
        final title = currentSong?.title ?? '';
        final subtitle =
            currentSong?.artist ??
            currentSong?.extras?['subtitle']?.toString() ??
            '';
        final extras = currentSong?.extras ?? const <String, dynamic>{};
        final artwork = currentSong == null
            ? Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.music_note_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SongThumbnail(
                  song: extras,
                  dp: MediaQuery.devicePixelRatioOf(context),
                  height: 52,
                  width: 52,
                  fit: BoxFit.cover,
                ),
              );
        final exitButton = IconButton(
          key: const ValueKey('mini-player-toggle'),
          tooltip: S.of(context).Exit_Mini_Player,
          onPressed: DesktopWindowService.instance.toggleMiniMode,
          icon: const Icon(Icons.picture_in_picture_alt, size: 20),
          visualDensity: VisualDensity.compact,
        );
        return Material(
          key: const ValueKey('desktop-mini-player'),
          color: theme.colorScheme.surface,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      artwork,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title.isEmpty ? S.of(context).Mini_Player : title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (subtitle.isNotEmpty)
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      exitButton,
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey('mini-player-previous'),
                        tooltip: S.of(context).Previous,
                        onPressed: mediaPlayer.player.seekToPrevious,
                        icon: const Icon(Icons.skip_previous_rounded, size: 24),
                        visualDensity: VisualDensity.compact,
                      ),
                      ValueListenableBuilder<ButtonState>(
                        valueListenable: mediaPlayer.buttonState,
                        builder: (context, buttonState, _) {
                          final playing = buttonState == ButtonState.playing;
                          return IconButton(
                            key: const ValueKey('mini-player-play-pause'),
                            tooltip: playing
                                ? S.of(context).Pause
                                : S.of(context).Play,
                            onPressed: () {
                              final player = mediaPlayer.player;
                              player.playing ? player.pause() : player.play();
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              minimumSize: const Size(36, 36),
                              maximumSize: const Size(36, 36),
                              padding: EdgeInsets.zero,
                            ),
                            iconSize: 22,
                            icon: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                          );
                        },
                      ),
                      IconButton(
                        key: const ValueKey('mini-player-next'),
                        tooltip: S.of(context).Next,
                        onPressed: mediaPlayer.player.seekToNext,
                        icon: const Icon(Icons.skip_next_rounded, size: 24),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _DesktopMiniSeekBar(
                          mediaPlayer: mediaPlayer,
                          format: _formatDuration,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DesktopMiniSeekBar extends StatefulWidget {
  const _DesktopMiniSeekBar({required this.mediaPlayer, required this.format});

  final MediaPlayer mediaPlayer;
  final String Function(Duration value) format;

  @override
  State<_DesktopMiniSeekBar> createState() => _DesktopMiniSeekBarState();
}

class _DesktopMiniSeekBarState extends State<_DesktopMiniSeekBar> {
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<ProgressBarState>(
      valueListenable: widget.mediaPlayer.progressBarState,
      builder: (context, progress, _) {
        final totalMs = progress.total.inMilliseconds > 0
            ? progress.total.inMilliseconds
            : 0;
        final max = totalMs > 0 ? totalMs.toDouble() : 1.0;
        final currentMs =
            (_dragMs ?? progress.current.inMilliseconds.toDouble()).clamp(
              0.0,
              max,
            );
        final enabled = totalMs > 0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 30,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                ),
                child: Slider(
                  key: const ValueKey('mini-player-seek'),
                  value: currentMs,
                  max: max,
                  onChanged: enabled
                      ? (value) => setState(() => _dragMs = value)
                      : null,
                  onChangeEnd: enabled
                      ? (value) {
                          setState(() => _dragMs = null);
                          widget.mediaPlayer.player.seek(
                            Duration(milliseconds: value.round()),
                          );
                        }
                      : null,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.format(
                      Duration(
                        milliseconds:
                            (_dragMs ?? progress.current.inMilliseconds)
                                .round(),
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  widget.format(progress.total),
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
