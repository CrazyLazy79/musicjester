import 'package:bloc/bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'equalizer_state.dart';

class EqualizerCubit extends Cubit<EqualizerState> {
  final MediaPlayer _mediaPlayer = GetIt.I<MediaPlayer>();

  final Map<int, double> _pendingBandGains = {};
  bool _flushingBandGains = false;
  int _parametersRequest = 0;

  EqualizerCubit() : super(const EqualizerLoading()) {
    _getEqualizerParameters();
  }

  Future<void> _getEqualizerParameters() async {
    if (isClosed) return;
    final request = ++_parametersRequest;
    if (!_mediaPlayer.supportsEqualizer) {
      if (request == _parametersRequest) emit(const EqualizerUnsupported());
      return;
    }
    try {
      final parameters = await _mediaPlayer.getEqualizerParameters();
      if (isClosed || request != _parametersRequest) return;
      final loaded = _parse(parameters);
      emit(loaded ?? const EqualizerUnsupported());
    } catch (_) {
      if (!isClosed && request == _parametersRequest) {
        emit(const EqualizerUnsupported());
      }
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
    if (isClosed || state is! EqualizerLoaded) return;
    await _mediaPlayer.setEqualizerEnabled(enabled);
    if (isClosed) return;
    await _getEqualizerParameters();
  }

  void _showBandGain(int index, double gain) {
    final current = state;
    if (current is! EqualizerLoaded) return;
    final bands = <Map<String, dynamic>>[];
    for (final raw in current.bands) {
      final band = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};
      if (band['index'] == index) band['gain'] = gain;
      bands.add(band);
    }
    emit(
      EqualizerLoaded(
        enabled: current.enabled,
        minDb: current.minDb,
        maxDb: current.maxDb,
        bands: bands,
      ),
    );
  }

  Future<void> setBandGain(int index, double gain) async {
    if (isClosed || state is! EqualizerLoaded) return;
    // Update the shown value at once. Only the latest gain for each band
    // stays in the write queue, so older slider events cannot win later.
    _showBandGain(index, gain);
    _pendingBandGains[index] = gain;
    // Invalidate a parameter fetch that started before this gain change so
    // its older platform values cannot overwrite the optimistic slider value.
    _parametersRequest++;
    if (_flushingBandGains) return;
    _flushingBandGains = true;
    try {
      while (!isClosed) {
        while (!isClosed && _pendingBandGains.isNotEmpty) {
          final entry = _pendingBandGains.entries.first;
          _pendingBandGains.remove(entry.key);
          await _mediaPlayer.setEqualizerBandGain(entry.key, entry.value);
        }
        if (isClosed) return;
        await _getEqualizerParameters();
        if (isClosed || _pendingBandGains.isEmpty) return;
      }
    } catch (_) {
      // Keep the last shown values when the platform rejects an update.
    } finally {
      _flushingBandGains = false;
    }
  }
}
