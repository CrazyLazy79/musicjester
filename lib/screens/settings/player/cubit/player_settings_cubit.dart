import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';

part 'player_settings_state.dart';

class PlayerSettingsCubit extends Cubit<PlayerSettingsState> {
  final SettingsManager _settings = GetIt.I<SettingsManager>();
  final MediaPlayer _player = GetIt.I<MediaPlayer>();

  late final VoidCallback _listener;

  PlayerSettingsCubit()
    : super(
        PlayerSettingsLoaded(
          skipSilence: GetIt.I<SettingsManager>().skipSilence,
          gaplessPlayback: GetIt.I<SettingsManager>().gaplessPlayback,
          playDownloadsFirst: GetIt.I<SettingsManager>().playDownloadsFirst,
          crossfadeSeconds: GetIt.I<SettingsManager>().crossfadeSeconds,
        ),
      ) {
    _listener = () {
      if (!isClosed) {
        _emitState();
      }
    };

    _settings.addListener(_listener);
  }

  void _emitState() {
    if (isClosed) return;

    emit(
      PlayerSettingsLoaded(
        skipSilence: _settings.skipSilence,
        gaplessPlayback: _settings.gaplessPlayback,
        playDownloadsFirst: _settings.playDownloadsFirst,
        crossfadeSeconds: _settings.crossfadeSeconds,
      ),
    );
  }

  Future<void> setSkipSilence(bool value) async {
    await _player.skipSilence(value);
    _settings.skipSilence = value;
    // listener will re-emit
  }

  void setGaplessPlayback(bool value) {
    _settings.gaplessPlayback = value;
  }

  void setPlayDownloadsFirst(bool value) {
    _settings.playDownloadsFirst = value;
  }

  void setCrossfadeSeconds(int value) {
    _settings.crossfadeSeconds = value;
    if (value == 0) _player.cancelCrossfade();
  }

  @override
  Future<void> close() {
    _settings.removeListener(_listener);
    return super.close();
  }
}
