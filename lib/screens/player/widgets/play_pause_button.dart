import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/media_player.dart';

class PlayPauseButton extends StatefulWidget {
  const PlayPauseButton({super.key, this.size = 30});

  final double size;

  @override
  State<PlayPauseButton> createState() => _PlayPauseButtonState();
}

class _PlayPauseButtonState extends State<PlayPauseButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: GetIt.I<MediaPlayer>().buttonState,
      builder: (context, buttonState, child) {
        final isPlaying = GetIt.I<MediaPlayer>().player.playing;
        if (isPlaying != playing) {
          playing = isPlaying;
          playing
              ? _animationController.forward()
              : _animationController.reverse();
        }
        return Semantics(
          button: true,
          label: isPlaying ? S.of(context).Pause : S.of(context).Play,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              GetIt.I<MediaPlayer>().player.playing
                  ? GetIt.I<MediaPlayer>().player.pause()
                  : GetIt.I<MediaPlayer>().player.play();
            },
            child: Container(
              height: 60,
              width: 60,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: (buttonState == ButtonState.loading)
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      color: Colors.black,
                      progress: _animationController,
                      size: 36,
                    ),
            ),
          ),
        );
      },
    );
  }
}
