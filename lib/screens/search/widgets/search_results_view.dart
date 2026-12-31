part of '../search_page.dart';

class _UnifiedResultsView extends StatelessWidget {
  const _UnifiedResultsView({
    required this.results,
    required this.sourceFilter,
    required this.typeFilter,
    required this.durationFilter,
  });

  final UnifiedSearchResults results;
  final SearchSourceFilter sourceFilter;
  final SearchTypeFilter typeFilter;
  final SearchDurationFilter durationFilter;

  @override
  Widget build(BuildContext context) {
    final enabled = context.read<SearchCubit>().enabledSources;
    final s = S.of(context);
    if (enabled.isEmpty) {
      return Center(child: Text(s.Turn_On_Source));
    }
    final downloads = GetIt.I<DownloadManager>();
    return ValueListenableBuilder<List<Map>>(
      valueListenable: downloads.downloadsNotifier,
      builder: (context, entries, _) {
        final downloadedIds = <String>{
          for (final entry in entries)
            if (entry['status'] == 'DOWNLOADED' &&
                (entry['videoId']?.toString() ?? '').isNotEmpty)
              entry['videoId'].toString(),
        };
        for (final sourceItems in results.results.values) {
          for (final item in sourceItems) {
            final id = item['videoId']?.toString() ?? '';
            if (id.isEmpty) continue;
            if (downloads.getDownload(id)?['status'] == 'DOWNLOADED') {
              downloadedIds.add(id);
            }
          }
        }
        final filtered = filterUnifiedSearchResults(
          results,
          sourceFilter: sourceFilter,
          typeFilter: typeFilter,
          durationFilter: durationFilter,
          downloadedIds: downloadedIds,
        );
        final selectedSource = sourceFilter.source;
        final sources = SearchSource.values
            .where(
              (source) =>
                  enabled.contains(source) &&
                  (selectedSource == null || selectedSource == source),
            )
            .toList();
        if (sources.isEmpty) {
          return Center(
            child: Text(
              s.Turn_On_Source_Name(_filterSourceLabel(context, sourceFilter)),
            ),
          );
        }
        final blocks = <Widget>[];
        for (final source in sources) {
          final items = filtered.itemsFor(source);
          final originalItems = results.itemsFor(source);
          final error = filtered.errorFor(source);
          blocks.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _sourceLabel(context, source),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (items.isNotEmpty)
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                key: ValueKey('search-play-all-${source.name}'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                ),
                                onPressed: () => GetIt.I<MediaPlayer>().playAll(
                                  items,
                                  queueId: 'search:${source.name}',
                                ),
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: Text(s.Play_All_Results),
                              ),
                              TextButton.icon(
                                key: ValueKey('search-shuffle-${source.name}'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                ),
                                onPressed: () {
                                  final shuffled =
                                      items
                                          .map(
                                            (item) =>
                                                Map<String, dynamic>.from(item),
                                          )
                                          .toList()
                                        ..shuffle();
                                  GetIt.I<MediaPlayer>().playAll(
                                    shuffled,
                                    queueId: 'search:${source.name}:shuffle',
                                  );
                                },
                                icon: const Icon(
                                  Icons.shuffle_rounded,
                                  size: 18,
                                ),
                                label: Text(s.Shuffle),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (filtered.isSkipped(source))
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(s.Skipped_While_Offline),
                    )
                  else if (error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(error),
                    )
                  else if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        originalItems.isEmpty
                            ? s.No_Matches_In(_sourceLabel(context, source))
                            : s.No_Matches_With_Filters(
                                _sourceLabel(context, source),
                              ),
                      ),
                    )
                  else
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 1,
                          horizontal: 4,
                        ),
                        child: _UnifiedSongTile(item: item, source: source),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        return SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1000),
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _SearchFilterBar(
                    sourceFilter: sourceFilter,
                    typeFilter: typeFilter,
                    durationFilter: durationFilter,
                  ),
                  ...blocks,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
