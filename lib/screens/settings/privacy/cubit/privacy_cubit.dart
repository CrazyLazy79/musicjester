import 'package:bloc/bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/app_logger.dart';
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
    if (isClosed) return;
    emit(
      state.copyWith(
        playbackHistory: _settingsManager.playbackHistory,
        searchHistory: _settingsManager.searchHistory,
      ),
    );
  }

  void togglePlaybackHistory(bool value) {
    if (isClosed) return;
    _settingsManager.playbackHistory = value;
    emit(state.copyWith(playbackHistory: value));
  }

  void toggleSearchHistory(bool value) {
    if (isClosed) return;
    _settingsManager.searchHistory = value;
    emit(state.copyWith(searchHistory: value));
  }

  Future<void> clearPlaybackHistory() async {
    if (isClosed) return;
    try {
      await _historyManager.songs.clear();
    } catch (e, s) {
      AppLogger.error(
        'privacy',
        'Could not clear playback history',
        error: e,
        stackTrace: s,
      );
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(lastAction: PrivacyAction.playbackDeleted));
  }

  Future<void> clearSearchHistory() async {
    if (isClosed) return;
    try {
      await _historyManager.searches.clear();
    } catch (e, s) {
      AppLogger.error(
        'privacy',
        'Could not clear search history',
        error: e,
        stackTrace: s,
      );
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(lastAction: PrivacyAction.searchDeleted));
  }

  void consumeAction() {
    if (isClosed) return;
    emit(state.copyWith(lastAction: null));
  }
}
