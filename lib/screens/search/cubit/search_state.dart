part of 'search_cubit.dart';

@immutable
sealed class SearchState {
  const SearchState();
}

final class SearchInitial extends SearchState {
  const SearchInitial();
}

final class SearchLoading extends SearchState {
  const SearchLoading();
}

final class SearchSuccess extends SearchState {
  final UnifiedSearchResults results;
  final SearchSourceFilter sourceFilter;
  final SearchTypeFilter typeFilter;
  final SearchDurationFilter durationFilter;

  const SearchSuccess(
    this.results, {
    this.sourceFilter = SearchSourceFilter.all,
    this.typeFilter = SearchTypeFilter.all,
    this.durationFilter = SearchDurationFilter.any,
  });
}
