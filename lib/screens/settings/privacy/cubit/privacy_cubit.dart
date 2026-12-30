import 'package:bloc/bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/settings_manager.dart';

import '../../../../services/history_manager.dart';

part 'privacy_state.dart';

class PrivacyCubit extends Cubit<PrivacyState> {
  final SettingsManager _settingsManager = GetIt.I<SettingsManager>();
  final HistoryManager _historyManager = GetIt.I<HistoryManager>();

  PrivacyCubit() : super(PrivacyState.initial()) {
    _load();
  }

  void _load() {
    emit(
      state.copyWith(
        playbackHistory: _settingsManager.playbackHistory,
        searchHistory: _settingsManager.searchHistory,
      ),
    );
  }

  void togglePlaybackHistory(bool value) {
    _settingsManager.playbackHistory = value;
    emit(state.copyWith(playbackHistory: value));
  }

  void toggleSearchHistory(bool value) {
    _settingsManager.searchHistory = value;
    emit(state.copyWith(searchHistory: value));
  }

  Future<void> clearPlaybackHistory() async {
    await _historyManager.songs.clear();
    emit(state.copyWith(lastAction: PrivacyAction.playbackDeleted));
  }

  Future<void> clearSearchHistory() async {
    await _historyManager.searches.clear();
    emit(state.copyWith(lastAction: PrivacyAction.searchDeleted));
  }

  void consumeAction() {
    emit(state.copyWith(lastAction: null));
  }
}
