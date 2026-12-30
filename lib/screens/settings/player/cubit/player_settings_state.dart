part of 'player_settings_cubit.dart';

@immutable
sealed class PlayerSettingsState {
  const PlayerSettingsState();
}

class PlayerSettingsLoaded extends PlayerSettingsState {
  final bool skipSilence;
  final bool gaplessPlayback;
  final bool playDownloadsFirst;
  final int crossfadeSeconds;

  const PlayerSettingsLoaded({
    required this.skipSilence,
    required this.gaplessPlayback,
    required this.playDownloadsFirst,
    required this.crossfadeSeconds,
  });
}
