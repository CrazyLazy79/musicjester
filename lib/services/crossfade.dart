/// Crossfade options in seconds. Zero turns crossfade off.
const List<int> crossfadeOptions = [0, 2, 4, 6, 8, 10, 12];

/// Keeps the crossfade length to one of [crossfadeOptions]. Unknown values
/// are changed to the nearest option.
int normalizeCrossfadeSeconds(int value) {
  if (value <= 0) return 0;
  if (value >= crossfadeOptions.last) return crossfadeOptions.last;
  final rounded = (value / 2).round() * 2;
  return crossfadeOptions.contains(rounded) ? rounded : 0;
}

/// Volume for the track that is ending: full volume until the fade zone,
/// then down to zero at the end of the track.
double fadeVolume({
  required double baseVolume,
  required Duration remaining,
  required Duration fadeDuration,
}) {
  if (fadeDuration <= Duration.zero) return baseVolume;
  if (remaining <= Duration.zero) return 0;
  if (remaining >= fadeDuration) return baseVolume;
  return baseVolume * remaining.inMilliseconds / fadeDuration.inMilliseconds;
}

/// Volume for the track that is starting: from zero up to [baseVolume]
/// during [durationMs] milliseconds.
double fadeInVolume({
  required double baseVolume,
  required int elapsedMs,
  required int durationMs,
}) {
  if (durationMs <= 0 || elapsedMs >= durationMs) return baseVolume;
  if (elapsedMs <= 0) return 0;
  return baseVolume * elapsedMs / durationMs;
}
