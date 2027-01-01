import 'package:bloc/bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'equalizer_state.dart';

class EqualizerCubit extends Cubit<EqualizerState> {
  final MediaPlayer _mediaPlayer = GetIt.I<MediaPlayer>();

  EqualizerCubit() : super(const EqualizerLoading()) {
    _getEqualizerParameters();
  }

  Future<void> _getEqualizerParameters() async {
    if (isClosed) return;
    if (!_mediaPlayer.supportsEqualizer) {
      emit(const EqualizerUnsupported());
      return;
    }
    try {
      final parameters = await _mediaPlayer.getEqualizerParameters();
      if (isClosed) return;
      final loaded = _parse(parameters);
      emit(loaded ?? const EqualizerUnsupported());
    } catch (_) {
      if (!isClosed) emit(const EqualizerUnsupported());
    }
  }

  EqualizerLoaded? _parse(Map parameters) {
    final bands = parameters['bands'];
    final minDb = parameters['minDecibels'];
    final maxDb = parameters['maxDecibels'];
    if (bands is! List || bands.isEmpty) return null;
    if (minDb is! num || maxDb is! num) return null;
    if (!minDb.isFinite || !maxDb.isFinite || minDb >= maxDb) return null;

    final cleanBands = <Map<String, dynamic>>[];
    for (var i = 0; i < bands.length; i++) {
      final raw = bands[i];
      if (raw is! Map) return null;
      final rawIndex = raw['index'];
      final index = rawIndex is int ? rawIndex : i;
      final gain = raw['gain'];
      final centerFrequency = raw['centerFrequency'];
      if (index < 0 || index >= bands.length) return null;
      if (gain is! num || !gain.isFinite) return null;
      if (centerFrequency is! num ||
          !centerFrequency.isFinite ||
          centerFrequency < 0) {
        return null;
      }
      cleanBands.add({
        'index': index,
        'gain': gain.toDouble(),
        'centerFrequency': centerFrequency.toDouble(),
      });
    }

    return EqualizerLoaded(
      enabled: GetIt.I<SettingsManager>().equalizerEnabled,
      maxDb: maxDb.toDouble(),
      minDb: minDb.toDouble(),
      bands: cleanBands,
    );
  }

  Future<void> toggle(bool enabled) async {
    if (state is! EqualizerLoaded) return;
    await _mediaPlayer.setEqualizerEnabled(enabled);
    await _getEqualizerParameters();
  }

  Future<void> setBandGain(int index, double gain) async {
    if (state is! EqualizerLoaded) return;
    await _mediaPlayer.setEqualizerBandGain(index, gain);
    await _getEqualizerParameters();
  }
}
