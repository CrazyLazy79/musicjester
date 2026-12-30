import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:yt_music/ytmusic.dart';

import '../../../services/history_manager.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  final YTMusic _ytmusic;
  late final UnifiedSearchService _unifiedSearch;
  Map<String, dynamic>? endpoint;
  late final SearchHistory _searchHistory;
  final Set<SearchSource> _enabledSources = {...SearchSource.values};
  String _lastQuery = '';

  SearchCubit(
    this._ytmusic, {
    this.endpoint,
    UnifiedSearchService? unifiedSearch,
  }) : super(SearchInitial()) {
    _unifiedSearch = unifiedSearch ?? UnifiedSearchService.fromApp();
    _searchHistory = GetIt.I<HistoryManager>().searches;
    if (endpoint != null) {
      search('');
    }
  }

  Set<SearchSource> get enabledSources => Set.unmodifiable(_enabledSources);

  Future<void> search(String query) async {
    _lastQuery = query.trim();
    await _runQuery(query, saveHistory: true);
  }

  /// Turns one search source on or off and runs the last query again.
  Future<void> setSourceEnabled(SearchSource source, bool enabled) async {
    if (enabled) {
      _enabledSources.add(source);
    } else {
      _enabledSources.remove(source);
    }
    if (endpoint != null || _lastQuery.isEmpty) {
      if (!isClosed) emit(const SearchInitial());
      return;
    }
    await _runQuery(_lastQuery, saveHistory: false);
  }

  Future<void> _runQuery(String query, {required bool saveHistory}) async {
    emit(const SearchLoading());
    if (saveHistory) {
      try {
        await _searchHistory.add(query);
      } catch (_) {
        // Search must still work when history cannot be saved.
      }
    }
    try {
      if (endpoint != null) {
        final feed = await _ytmusic.search(query, endpoint: endpoint);
        if (isClosed) return;
        emit(
          SearchSuccess(
            sections: feed['sections'],
            continuation: feed['continuation'],
            loadingMore: false,
          ),
        );
        return;
      }
      final results = await _unifiedSearch.search(
        _lastQuery,
        enabled: _enabledSources,
      );
      if (isClosed) return;
      emit(UnifiedSearchSuccess(query: _lastQuery, results: results));
    } catch (e, st) {
      debugPrint(e.toString());
      debugPrint(st.toString());
      if (!isClosed) emit(SearchError(e.toString(), st.toString()));
    }
  }

  Future<void> fetchNext() async {
    final current = state;
    if (current is! SearchSuccess) return;
    if (current.loadingMore || current.continuation == null) return;
    emit(current.copyWith(loadingMore: true));
    try {
      final feed = await _ytmusic.search(
        '',
        endpoint: endpoint,
        additionalParams: current.continuation!,
      );
      if (isClosed) return;
      emit(
        SearchSuccess(
          sections: [...current.sections, ...feed['sections']],
          continuation: feed['continuation'],
          loadingMore: false,
        ),
      );
    } catch (e, st) {
      emit(SearchError(e.toString(), st.toString()));
    }
  }

  Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    try {
      List<Map<String, dynamic>> suggestions = await _ytmusic
          .getSearchSuggestions(query);
      return suggestions.isNotEmpty ? suggestions : _searchHistory.getList();
    } catch (e) {
      return [];
    }
  }
}
