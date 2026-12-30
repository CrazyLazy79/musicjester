import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:yt_music/ytmusic.dart';

import '../../../services/history_manager.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._ytmusic, {UnifiedSearchService? unifiedSearch})
    : _unifiedSearch = unifiedSearch ?? UnifiedSearchService.fromApp(),
      super(const SearchInitial()) {
    _searchHistory = GetIt.I<HistoryManager>().searches;
  }

  final YTMusic _ytmusic;
  final UnifiedSearchService _unifiedSearch;
  late final SearchHistory _searchHistory;
  final Set<SearchSource> _enabledSources = {...SearchSource.values};
  String _query = '';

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
    if (_query.isEmpty) {
      if (!isClosed) emit(const SearchInitial());
      return;
    }
    await _runSearch();
  }

  Future<void> _runSearch() async {
    emit(const SearchLoading());
    final results = await _unifiedSearch.search(
      _query,
      enabled: _enabledSources,
    );
    if (!isClosed) emit(SearchSuccess(results));
  }

  Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    try {
      final suggestions = await _ytmusic.getSearchSuggestions(query);
      return suggestions.isNotEmpty ? suggestions : _searchHistory.getList();
    } catch (_) {
      return [];
    }
  }
}
