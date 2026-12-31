part of '../media_player.dart';

mixin _MediaPlayerEqualizer on ChangeNotifier {
  final _loudnessEnhancer = AndroidLoudnessEnhancer();
  AndroidEqualizer? _equalizer;
  AndroidEqualizerParameters? _equalizerParams;

  Future<void> _loadLoudnessEnhancer() async {
    await _loudnessEnhancer.setEnabled(
      GetIt.I<SettingsManager>().loudnessEnabled,
    );

    await _loudnessEnhancer.setTargetGain(
      GetIt.I<SettingsManager>().loudnessTargetGain,
    );
  }

  Future<Map> getEqualizerParameters() async {
    Map storedParams = GetIt.I<SettingsManager>().equalizerParameters;
    if (storedParams.isNotEmpty) return storedParams;
    _equalizerParams = await _equalizer!.parameters;
    await GetIt.I<SettingsManager>().setEqualizerParameters(
      _equalizerParams!.toMap(),
    );
    return GetIt.I<SettingsManager>().equalizerParameters;
  }

  Future<void> _loadEqualizer() async {
    if (!Platform.isAndroid || _equalizer == null) return;
    await _equalizer!.setEnabled(GetIt.I<SettingsManager>().equalizerEnabled);
    _equalizer!.parameters.then((value) async {
      _equalizerParams ??= value;
      if (GetIt.I<SettingsManager>().equalizerParameters.isEmpty) {
        GetIt.I<SettingsManager>().setEqualizerParameters(
          _equalizerParams!.toMap(),
        );
      } else {
        List<double> storedBandsGain =
            GetIt.I<SettingsManager>().equalizerBandsGain;
        final List<AndroidEqualizerBand> bands = _equalizerParams!.bands;
        for (var e in bands) {
          final gain = storedBandsGain.isNotEmpty
              ? storedBandsGain[e.index]
              : 0.0;
          _equalizerParams!.bands[e.index].setGain(gain);
        }
      }
    });
  }

  Future<void> setLoudnessEnabled(bool value) async {
    await _loudnessEnhancer.setEnabled(value);
    GetIt.I<SettingsManager>().loudnessEnabled = value;
  }

  Future<void> setEqualizerEnabled(bool value) async {
    await _equalizer?.setEnabled(value);
    GetIt.I<SettingsManager>().equalizerEnabled = value;
  }

  Future<void> setLoudnessTargetGain(double value) async {
    await _loudnessEnhancer.setTargetGain(value);
    GetIt.I<SettingsManager>().loudnessTargetGain = value;
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {
    await GetIt.I<SettingsManager>().setEqualizerBandsGain(bandIndex, gain);
    _equalizerParams = await _equalizer!.parameters;
    await _equalizerParams!.bands[bandIndex].setGain(gain);
  }
}
