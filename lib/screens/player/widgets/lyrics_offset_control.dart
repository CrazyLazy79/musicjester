import 'package:flutter/material.dart';
import 'package:gyawun/services/lyrics_timing.dart';

/// Row with the lyrics timing offset: minus, current value, plus.
///
/// Tap the value to reset the offset to zero.
class LyricsOffsetControl extends StatelessWidget {
  const LyricsOffsetControl({
    required this.offsetMs,
    required this.onChanged,
    super.key,
  });

  final int offsetMs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = normalizeLyricsOffsetMs(offsetMs);
    final canDecrease = value > minLyricsOffsetMs;
    final canIncrease = value < maxLyricsOffsetMs;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const ValueKey('lyrics-offset-later'),
          tooltip: 'Lyrics later',
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          icon: const Icon(Icons.remove),
          onPressed: canDecrease
              ? () => onChanged(adjustLyricsOffsetMs(value, -1))
              : null,
        ),
        Tooltip(
          message: 'Reset lyrics offset',
          child: InkWell(
            key: const ValueKey('lyrics-offset-reset'),
            borderRadius: BorderRadius.circular(6),
            onTap: value == 0 ? null : () => onChanged(0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                'Lyrics ${formatLyricsOffset(value)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('lyrics-offset-earlier'),
          tooltip: 'Lyrics earlier',
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          icon: const Icon(Icons.add),
          onPressed: canIncrease
              ? () => onChanged(adjustLyricsOffsetMs(value, 1))
              : null,
        ),
      ],
    );
  }
}
