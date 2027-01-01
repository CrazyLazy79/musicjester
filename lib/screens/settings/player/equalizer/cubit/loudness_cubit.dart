import 'package:bloc/bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'loudness_state.dart';

class LoudnessCubit extends Cubit<LoudnessState> {
  final MediaPlayer _mediaPlayer = GetIt.I<MediaPlayer>();

  bool _writingGain = false;
  double? _pendingGain;

  LoudnessCubit()
    : super(
        LoudnessState(
          enabled: GetIt.I<SettingsManager>().loudnessEnabled,
          targetGain: GetIt.I<SettingsManager>().loudnessTargetGain,
        ),
      );

  Future<void> toggle(bool enabled) async {
    if (isClosed) return;
    await _mediaPlayer.setLoudnessEnabled(enabled);
    if (isClosed) return;
    emit(state.copyWith(enabled: enabled));
  }

  Future<void> setTargetGain(double gain) async {
    if (isClosed) return;
    // Show the new value at once so the slider follows the finger. Writes
    // are coalesced so many slider steps do not race each other.
    emit(state.copyWith(targetGain: gain));
    _pendingGain = gain;
    await _flushTargetGain();
  }

  Future<void> _flushTargetGain() async {
    if (_writingGain) return;
    _writingGain = true;
    try {
      while (!isClosed && _pendingGain != null) {
        final gain = _pendingGain!;
        _pendingGain = null;
        await _mediaPlayer.setLoudnessTargetGain(gain);
      }
    } catch (_) {
      // Keep the last shown value when the platform write fails.
    } finally {
      _writingGain = false;
    }
  }
}
