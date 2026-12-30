import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';

/// Play-all button for a playlist, favourites or downloads list.
///
/// When the list is the active queue and music is playing, the play icon
/// changes to moving bars. A tap then pauses or resumes playback instead of
/// starting the list again.
class PlayAllButton extends StatelessWidget {
  const PlayAllButton({
    super.key,
    required this.songs,
    required this.queueId,
    this.label,
    this.style,
    this.circle = false,
    this.iconSize = 24,
  });

  final List songs;
  final String queueId;

  /// When null the button shows only the icon in a round button.
  final String? label;
  final ButtonStyle? style;
  final bool circle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final player = GetIt.I<MediaPlayer>();
    return ValueListenableBuilder<ButtonState>(
      valueListenable: player.buttonState,
      builder: (context, buttonState, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: player.activeQueueId,
          builder: (context, activeQueueId, _) {
            final isActive = activeQueueId == queueId;
            final isPlaying =
                isActive && buttonState == ButtonState.playing;
            Future<void> onPressed() async {
              if (isActive) {
                if (isPlaying) {
                  await player.player.pause();
                } else {
                  await player.player.play();
                }
                return;
              }
              if (songs.isEmpty) return;
              await player.playAll(songs, queueId: queueId);
            }

            final icon = AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: isPlaying
                  ? NowPlayingBars(
                      key: const ValueKey('playing'),
                      size: iconSize,
                    )
                  : Icon(
                      FluentIcons.play_24_filled,
                      key: const ValueKey('play'),
                      size: iconSize,
                    ),
            );

            if (circle) {
              return FilledButton(
                style: style ??
                    FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(14),
                      minimumSize: const Size(56, 56),
                    ),
                onPressed: onPressed,
                child: Tooltip(
                  message: isPlaying ? 'Pause' : 'Play it',
                  child: icon,
                ),
              );
            }
            return FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: icon,
              label: Text(label ?? 'Play All'),
            );
          },
        );
      },
    );
  }
}

/// Three small bars that move up and down to show that music is playing.
class NowPlayingBars extends StatefulWidget {
  const NowPlayingBars({super.key, this.size = 24});

  final double size;

  @override
  State<NowPlayingBars> createState() => _NowPlayingBarsState();
}

class _NowPlayingBarsState extends State<NowPlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    final barWidth = widget.size * 0.16;
    final maxHeight = widget.size * 0.85;
    const phases = [0.0, 0.35, 0.7];

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final phase in phases) ...[
                Container(
                  width: barWidth,
                  height: maxHeight *
                      (0.3 +
                          0.7 *
                              (0.5 +
                                  0.5 *
                                      math.sin(
                                        2 * math.pi * (t + phase),
                                      ))),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(barWidth / 2),
                  ),
                ),
                if (phase != phases.last) SizedBox(width: widget.size * 0.1),
              ],
            ],
          );
        },
      ),
    );
  }
}
