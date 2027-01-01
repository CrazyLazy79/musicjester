part of '../media_player.dart';

/// Fits stored equalizer bands to the bands of the current device.
///
/// Stored settings may come from another device or an old backup. Gains are
/// matched by band index and clamped to the device range; missing bands get
/// their device default.
Map<String, dynamic> mergeEqualizerParameters(
  Map deviceParameters,
  Map storedParameters,
) {
  final result = Map<String, dynamic>.from(deviceParameters);
  final deviceBands = deviceParameters['bands'];
  if (deviceBands is! List) return result;
  final minDb = (deviceParameters['minDecibels'] as num?)?.toDouble() ?? -15.0;
  final maxDb = (deviceParameters['maxDecibels'] as num?)?.toDouble() ?? 15.0;
  final storedByIndex = <int, double>{};
  final storedBands = storedParameters['bands'];
  if (storedBands is List) {
    for (var i = 0; i < storedBands.length; i++) {
      final band = storedBands[i];
      if (band is! Map) continue;
      final rawIndex = band['index'];
      final index = rawIndex is int ? rawIndex : i;
      final gain = band['gain'];
      if (index < 0 ||
          index >= deviceBands.length ||
          gain is! num ||
          !gain.isFinite) {
        continue;
      }
      storedByIndex[index] = gain.toDouble().clamp(minDb, maxDb).toDouble();
    }
  }
  final bands = <Map<String, dynamic>>[];
  for (var i = 0; i < deviceBands.length; i++) {
    final raw = deviceBands[i];
    if (raw is! Map) continue;
    final band = Map<String, dynamic>.from(raw);
    final rawIndex = band['index'];
    final index = rawIndex is int ? rawIndex : i;
    final existing = band['gain'];
    final fallback = existing is num && existing.isFinite
        ? existing.toDouble().clamp(minDb, maxDb).toDouble()
        : 0.0;
    band['gain'] = storedByIndex[index] ?? fallback;
    bands.add(band);
  }
  result['bands'] = bands;
  return result;
}

bool _sameEqualizerNumber(Object? a, Object? b) {
  if (a == null || b == null) return a == b;
  if (a is! num || b is! num || !a.isFinite || !b.isFinite) return false;
  final scale = a.abs() > b.abs() ? a.abs() : b.abs();
  return (a - b).abs() <= 1e-6 * (scale > 1 ? scale : 1);
}

/// True when [stored] has the same band layout and range as [device].
@visibleForTesting
bool equalizerMatchesDevice(Map stored, Map device) {
  final storedBands = stored['bands'];
  final deviceBands = device['bands'];
  if (stored.isEmpty || storedBands is! List || deviceBands is! List) {
    return false;
  }
  if (storedBands.length != deviceBands.length) return false;
  if (!_sameEqualizerNumber(stored['minDecibels'], device['minDecibels'])) {
    return false;
  }
  if (!_sameEqualizerNumber(stored['maxDecibels'], device['maxDecibels'])) {
    return false;
  }
  for (var i = 0; i < deviceBands.length; i++) {
    final storedBand = storedBands[i];
    final deviceBand = deviceBands[i];
    if (storedBand is! Map || deviceBand is! Map) return false;
    if (storedBand['index'] != deviceBand['index']) return false;
    if (!_sameEqualizerNumber(
      storedBand['centerFrequency'],
      deviceBand['centerFrequency'],
    )) {
      return false;
    }
  }
  return true;
}

mixin _MediaPlayerEqualizer on _MediaPlayerBase {
  bool get supportsEqualizer => Platform.isAndroid && _equalizer != null;

  @override
  Future<void> _loadLoudnessEnhancer() async {
    await _loudnessEnhancer.setEnabled(
      GetIt.I<SettingsManager>().loudnessEnabled,
    );

    await _loudnessEnhancer.setTargetGain(
      GetIt.I<SettingsManager>().loudnessTargetGain,
    );
  }

  Future<Map> getEqualizerParameters() async {
    final settings = GetIt.I<SettingsManager>();
    final storedParams = settings.equalizerParameters;
    if (!supportsEqualizer) return storedParams;
    final params = _equalizerParams ??= await _equalizer!.parameters;
    final deviceMap = params.toMap();
    if (equalizerMatchesDevice(storedParams, deviceMap)) {
      return storedParams;
    }
    final merged = mergeEqualizerParameters(deviceMap, storedParams);
    await settings.setEqualizerParameters(merged);
    return settings.equalizerParameters;
  }

  @override
  Future<void> _loadEqualizer() async {
    if (!Platform.isAndroid || _equalizer == null) return;
    await _equalizer!.setEnabled(GetIt.I<SettingsManager>().equalizerEnabled);
    _equalizer!.parameters.then((value) async {
      _equalizerParams ??= value;
      final params = _equalizerParams!;
      final settings = GetIt.I<SettingsManager>();
      final deviceMap = params.toMap();
      if (!equalizerMatchesDevice(settings.equalizerParameters, deviceMap)) {
        await settings.setEqualizerParameters(
          mergeEqualizerParameters(deviceMap, settings.equalizerParameters),
        );
      }
      final storedBandsGain = settings.equalizerBandsGain;
      final List<AndroidEqualizerBand> bands = params.bands;
      for (final band in bands) {
        var gain = band.index >= 0 && band.index < storedBandsGain.length
            ? storedBandsGain[band.index]
            : 0.0;
        gain = gain.clamp(params.minDecibels, params.maxDecibels).toDouble();
        await band.setGain(gain);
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
    final safe = value.isFinite ? value.clamp(-1.0, 1.0).toDouble() : 0.0;
    await _loudnessEnhancer.setTargetGain(safe);
    GetIt.I<SettingsManager>().loudnessTargetGain = safe;
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {
    if (_equalizer == null) return;
    final params = _equalizerParams ??= await _equalizer!.parameters;
    if (bandIndex < 0 || bandIndex >= params.bands.length) return;
    final safe = gain.isFinite
        ? gain.clamp(params.minDecibels, params.maxDecibels).toDouble()
        : 0.0;
    await GetIt.I<SettingsManager>().setEqualizerBandsGain(bandIndex, safe);
    await params.bands[bandIndex].setGain(safe);
  }
}
