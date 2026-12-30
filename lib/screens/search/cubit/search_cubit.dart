import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:yt_music/ytmusic.dart';

import '../../../services/history_manager.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(
    this._ytmusic, {
    UnifiedSearchService? unifiedSearch,
    SettingsManager? settings,
  }) : _unifiedSearch = unifiedSearch ?? UnifiedSearchService.fromApp(),
       _settings = settings ?? GetIt.I<SettingsManager>(),
       super(const SearchInitial()) {
    _searchHistory = GetIt.I<HistoryManager>().searches;
    final saved = _settings.savedSearchSources;
    if (saved != null) {
      _enabledSources
        ..clear()
        ..addAll(SearchSource.values.where((s) => saved.contains(s.name)));
    }
    _reconnectSubscription = NetworkStatus.onReconnect.listen(
      (_) => _refreshSkippedOnReconnect(),
      onError: (_) {},
    );
  }

  final YTMusic _ytmusic;
  final UnifiedSearchService _unifiedSearch;
  final SettingsManager _settings;
  late final SearchHistory _searchHistory;
  final Set<SearchSource> _enabledSources = {...SearchSource.values};
  String _query = '';
  bool _hasSkipped = false;
  StreamSubscription<void>? _reconnectSubscription;

  Set<SearchSource> get enabledSources => Set.unmodifiable(_enabledSources);

  Future<void> search(String query) async {
    _query = query.trim();
    if (_query.isNotEmpty) {
      try {
        await _searchHistory.add(_query);
      } catch (_) {
        // Search must still work when history cannot be saved.
      }
    }
    await _runSearch();
  }

  /// Turns one search source on or off and runs the last query again.
  Future<void> setSourceEnabled(SearchSource source, bool enabled) async {
    if (enabled) {
      _enabledSources.add(source);
    } else {
      _enabledSources.remove(source);
    }
    _settings.setSearchSources(_enabledSources.map((s) => s.name).toSet());
    if (_query.isEmpty) return;
    await _runSearch();
  }

  Future<void> _runSearch() async {
    emit(const SearchLoading());
    final results = await _unifiedSearch.search(
      _query,
      enabled: _enabledSources,
    );
    _hasSkipped = results.skipped.isNotEmpty;
    if (!isClosed) emit(SearchSuccess(results));
  }

  Future<void> _refreshSkippedOnReconnect() async {
    if (isClosed || _query.isEmpty || !_hasSkipped) return;
    _hasSkipped = false;
    await _runSearch();
  }

  @override
  Future<void> close() async {
    await _reconnectSubscription?.cancel();
    return super.close();
  }

  Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (await NetworkStatus.isOffline()) return _searchHistory.getList();
    try {
      final suggestions = await _ytmusic.getSearchSuggestions(query);
      return suggestions.isNotEmpty ? suggestions : _searchHistory.getList();
    } catch (_) {
      return [];
    }
  }
}
