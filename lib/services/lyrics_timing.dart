import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart';

/// Smallest lyrics offset: lyrics show 10 seconds later.
const int minLyricsOffsetMs = -10000;

/// Largest lyrics offset: lyrics show 10 seconds earlier.
const int maxLyricsOffsetMs = 10000;

/// One button press changes the offset by 0.5 seconds.
const int lyricsOffsetStepMs = 500;

/// Rounds [value] to the nearest step and keeps it in the allowed range.
int normalizeLyricsOffsetMs(num value) {
  if (!value.isFinite) return 0;
  final clamped = value.clamp(minLyricsOffsetMs, maxLyricsOffsetMs);
  final rounded = (clamped / lyricsOffsetStepMs).round() * lyricsOffsetStepMs;
  return rounded.clamp(minLyricsOffsetMs, maxLyricsOffsetMs).toInt();
}

/// Moves the offset by [steps] steps of 0.5 seconds.
///
/// A positive offset shows the lyrics earlier. A negative offset shows them
/// later.
int adjustLyricsOffsetMs(int currentMs, int steps) {
  return normalizeLyricsOffsetMs(
    normalizeLyricsOffsetMs(currentMs) + steps * lyricsOffsetStepMs,
  );
}

/// Cleans a saved map of song IDs to offsets. Zero and broken entries are
/// dropped, and every kept value is rounded and clamped.
Map<String, int> normalizeLyricsOffsets(Object? raw) {
  final offsets = <String, int>{};
  if (raw is! Map) return offsets;
  for (final entry in raw.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key is! String || key.isEmpty || value is! num || !value.isFinite) {
      continue;
    }
    final offset = normalizeLyricsOffsetMs(value);
    if (offset != 0) offsets[key] = offset;
  }
  return offsets;
}

/// Text for the offset control, for example `+0.5 s` or `-1.0 s`.
String formatLyricsOffset(int offsetMs) {
  final value = normalizeLyricsOffsetMs(offsetMs);
  if (value == 0) return '0.0 s';
  final sign = value > 0 ? '+' : '-';
  return '$sign${(value.abs() / 1000).toStringAsFixed(1)} s';
}

/// Synced lyrics preset. The active line is pure white and bold, while the
/// other lines stay dim. The white highlight fills the played words.
final LyricPreset syncedLyricsPreset = LyricPresets.appleMusic.copyWith(
  textStyle: const TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: Color(0x99FFFFFF),
  ),
  activeTextStyle: const TextStyle(
    color: Color(0xFFFFFFFF),
    fontWeight: FontWeight.w800,
  ),
  highlight: const LyricHighlight.solid(Color(0xFFFFFFFF), tailFadeWidth: 16),
);
