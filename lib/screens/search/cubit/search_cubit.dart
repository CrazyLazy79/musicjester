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
  int _searchRequestId = 0;
  bool _hasSkipped = false;
  StreamSubscription<void>? _reconnectSubscription;
  SearchCancelToken? _searchCancelToken;
  Set<String> _coveredYouTubeFilters = {};
  SearchSourceFilter _sourceFilter = SearchSourceFilter.all;
  SearchTypeFilter _typeFilter = SearchTypeFilter.all;
  SearchDurationFilter _durationFilter = SearchDurationFilter.any;

  Set<SearchSource> get enabledSources => Set.unmodifiable(_enabledSources);
  SearchSourceFilter get sourceFilter => _sourceFilter;
  SearchTypeFilter get typeFilter => _typeFilter;
  SearchDurationFilter get durationFilter => _durationFilter;

  /// Recent search entries, newest first.
  List<Map<String, dynamic>> _recentSearchEntries() =>
      _searchHistory.getList().reversed.toList();

  /// Recent search words, newest first.
  List<String> get recentSearches {
    return _recentSearchEntries()
        .map((entry) => entry['query']?.toString() ?? '')
        .where((query) => query.trim().isNotEmpty)
        .take(8)
        .toList();
  }

  Future<void> clearRecentSearches() async {
    await _searchHistory.clear();
  }

  void clearSearch() {
    _searchRequestId++;
    _searchCancelToken?.cancel();
    _searchCancelToken = null;
    _coveredYouTubeFilters = {};
    _query = '';
    _hasSkipped = false;
    if (!isClosed) emit(const SearchInitial());
  }

  void setSourceFilter(SearchSourceFilter value) {
    _sourceFilter = value;
    _emitFilters();
  }

  void setTypeFilter(SearchTypeFilter value) {
    if (_typeFilter == value) return;
    _typeFilter = value;
    if (_query.isEmpty) {
      _emitFilters();
      return;
    }
    // A narrower earlier search may not have asked YouTube for this type.
    final needsStreamingFilters =
        _enabledSources.contains(SearchSource.streaming) &&
        !youTubeSearchFiltersFor(
          value,
        ).every(_coveredYouTubeFilters.contains);
    if (needsStreamingFilters) {
      final requestId = ++_searchRequestId;
      unawaited(_runSearch(requestId));
    } else {
      _emitFilters();
    }
  }

  void setDurationFilter(SearchDurationFilter value) {
    _durationFilter = value;
    _emitFilters();
  }

  void _emitFilters() {
    if (isClosed) return;
    final current = state;
    if (current is SearchSuccess) {
      emit(
        SearchSuccess(
          current.results,
          sourceFilter: _sourceFilter,
          typeFilter: _typeFilter,
          durationFilter: _durationFilter,
        ),
      );
    }
  }

  Future<void> search(String query) async {
    _query = query.trim();
    final requestId = ++_searchRequestId;
    if (_query.isNotEmpty) {
      // Saving history must not delay the first search request.
      unawaited(_saveHistory(_query));
    }
    await _runSearch(requestId);
  }

  Future<void> _saveHistory(String query) async {
    try {
      await _searchHistory.add(query);
    } catch (_) {
      // Search must still work when history cannot be saved.
    }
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
    final requestId = ++_searchRequestId;
    await _runSearch(requestId);
  }

  Future<void> _runSearch(int requestId) async {
    if (isClosed || requestId != _searchRequestId) return;
    final query = _query;
    _searchCancelToken?.cancel();
    final token = SearchCancelToken();
    _searchCancelToken = token;
    _coveredYouTubeFilters = _enabledSources.contains(SearchSource.streaming)
        ? youTubeSearchFiltersFor(_typeFilter)
        : {};
    emit(const SearchLoading());
    UnifiedSearchResults? lastEmitted;
    final results = await _unifiedSearch.search(
      query,
      enabled: _enabledSources,
      type: _typeFilter,
      cancelToken: token,
      onUpdate: (partial) {
        if (isClosed || requestId != _searchRequestId || token.isCancelled) {
          return;
        }
        _hasSkipped = partial.skipped.isNotEmpty;
        lastEmitted = partial;
        emit(
          SearchSuccess(
            partial,
            sourceFilter: _sourceFilter,
            typeFilter: _typeFilter,
            durationFilter: _durationFilter,
          ),
        );
      },
    );
    if (isClosed || requestId != _searchRequestId || token.isCancelled) return;
    if (identical(_searchCancelToken, token)) _searchCancelToken = null;
    _hasSkipped = results.skipped.isNotEmpty;
    if (!identical(lastEmitted, results)) {
      emit(
        SearchSuccess(
          results,
          sourceFilter: _sourceFilter,
          typeFilter: _typeFilter,
          durationFilter: _durationFilter,
        ),
      );
    }
  }

  Future<void> _refreshSkippedOnReconnect() async {
    if (isClosed || _query.isEmpty || !_hasSkipped) return;
    _hasSkipped = false;
    final requestId = ++_searchRequestId;
    await _runSearch(requestId);
  }

  @override
  Future<void> close() async {
    _searchCancelToken?.cancel();
    _searchCancelToken = null;
    await _reconnectSubscription?.cancel();
    return super.close();
  }

  Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.trim().isEmpty) return [];
    if (await NetworkStatus.isOffline()) return _recentSearchEntries();
    try {
      final suggestions = await _ytmusic.getSearchSuggestions(query);
      return suggestions.isNotEmpty ? suggestions : _recentSearchEntries();
    } catch (_) {
      return _recentSearchEntries();
    }
  }
}
