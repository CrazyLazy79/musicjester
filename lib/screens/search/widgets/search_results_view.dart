part of '../search_page.dart';

class _SearchBlock {
  final SearchSource source;
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> originalItems;
  final List<Map<String, dynamic>> playableItems;
  final String? error;
  final bool skipped;
  final bool pending;

  const _SearchBlock({
    required this.source,
    required this.items,
    required this.originalItems,
    required this.playableItems,
    required this.error,
    required this.skipped,
    required this.pending,
  });
}

class _ResultsLayout {
  final List<SearchSource> sources;
  final List<_SearchBlock> blocks;

  const _ResultsLayout({required this.sources, required this.blocks});
}

class _UnifiedResultsView extends StatefulWidget {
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
  State<_UnifiedResultsView> createState() => _UnifiedResultsViewState();
}

class _UnifiedResultsViewState extends State<_UnifiedResultsView> {
  UnifiedSearchResults? _cacheResults;
  SearchSourceFilter? _cacheSourceFilter;
  SearchTypeFilter? _cacheTypeFilter;
  SearchDurationFilter? _cacheDurationFilter;
  String? _cacheEnabledSignature;
  List<Map>? _cacheEntries;
  _ResultsLayout? _layout;

  @override
  Widget build(BuildContext context) {
    final enabled = context.read<SearchCubit>().enabledSources;
    final s = S.of(context);
    if (enabled.isEmpty) {
      return Center(child: Text(s.Turn_On_Source));
    }
    final downloads = GetIt.I<DownloadManager>();
    if (widget.typeFilter == SearchTypeFilter.downloaded) {
      return ValueListenableBuilder<List<Map>>(
        valueListenable: downloads.downloadsNotifier,
        builder: (context, entries, _) =>
            _buildResults(context, enabled, downloads, entries),
      );
    }
    return _buildResults(context, enabled, downloads, null);
  }

  String _enabledSignature(Set<SearchSource> enabled) =>
      SearchSource.values
          .where(enabled.contains)
          .map((source) => source.name)
          .join(',');

  Set<String> _downloadedIds(List<Map> entries, DownloadManager downloads) {
    final ids = <String>{};
    for (final entry in entries) {
      if (entry['status'] != 'DOWNLOADED') continue;
      final id = entry['videoId']?.toString() ?? '';
      if (id.isNotEmpty) ids.add(id);
    }
    for (final entry in widget.results.results.entries) {
      for (final item in entry.value) {
        final id = item['videoId']?.toString() ?? '';
        if (id.isEmpty || ids.contains(id)) continue;
        if (entry.key == SearchSource.streaming &&
            downloads.findExistingCopy(Map<String, dynamic>.from(item)) !=
                null) {
          ids.add(id);
        }
      }
    }
    return ids;
  }

  _ResultsLayout _layoutFor(
    Set<SearchSource> enabled,
    String enabledSignature,
    Set<String> Function() downloadedIds,
    List<Map>? entries,
  ) {
    final matches =
        identical(_cacheResults, widget.results) &&
        _cacheSourceFilter == widget.sourceFilter &&
        _cacheTypeFilter == widget.typeFilter &&
        _cacheDurationFilter == widget.durationFilter &&
        _cacheEnabledSignature == enabledSignature &&
        (widget.typeFilter != SearchTypeFilter.downloaded ||
            identical(_cacheEntries, entries));
    final cached = _layout;
    if (matches && cached != null) return cached;

    final filtered = filterUnifiedSearchResults(
      widget.results,
      sourceFilter: widget.sourceFilter,
      typeFilter: widget.typeFilter,
      durationFilter: widget.durationFilter,
      downloadedIds: downloadedIds(),
    );
    final selectedSource = widget.sourceFilter.source;
    final sources = SearchSource.values
        .where(
          (source) =>
              enabled.contains(source) &&
              (selectedSource == null || selectedSource == source),
        )
        .toList();
    final blocks = <_SearchBlock>[];
    for (final source in sources) {
      final items = filtered.itemsFor(source);
      blocks.add(
        _SearchBlock(
          source: source,
          items: items,
          originalItems: widget.results.itemsFor(source),
          playableItems: items.where(isPlayableSearchResult).toList(),
          error: filtered.errorFor(source),
          skipped: filtered.isSkipped(source),
          pending: filtered.isPending(source),
        ),
      );
    }
    _cacheResults = widget.results;
    _cacheSourceFilter = widget.sourceFilter;
    _cacheTypeFilter = widget.typeFilter;
    _cacheDurationFilter = widget.durationFilter;
    _cacheEnabledSignature = enabledSignature;
    _cacheEntries = entries;
    _layout = _ResultsLayout(sources: sources, blocks: blocks);
    return _layout!;
  }

  Widget _centered(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: child,
        ),
      ),
    );
  }

  Widget _statusText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(text),
    );
  }

  Widget _buildHeader(BuildContext context, _SearchBlock block) {
    final s = S.of(context);
    final source = block.source;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _sourceLabel(context, source),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (block.playableItems.isNotEmpty)
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  key: ValueKey('search-play-all-${source.name}'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => GetIt.I<MediaPlayer>().playAll(
                    block.playableItems,
                    queueId: 'search:${source.name}',
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(s.Play_All_Results),
                ),
                TextButton.icon(
                  key: ValueKey('search-shuffle-${source.name}'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () {
                    final shuffled =
                        block.playableItems
                            .map((item) => Map<String, dynamic>.from(item))
                            .toList()
                          ..shuffle();
                    GetIt.I<MediaPlayer>().playAll(
                      shuffled,
                      queueId: 'search:${source.name}:shuffle',
                    );
                  },
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(s.Shuffle),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    Set<SearchSource> enabled,
    DownloadManager downloads,
    List<Map>? entries,
  ) {
    final s = S.of(context);
    final enabledSignature = _enabledSignature(enabled);
    final layout = _layoutFor(
      enabled,
      enabledSignature,
      () => widget.typeFilter == SearchTypeFilter.downloaded
          ? _downloadedIds(entries ?? const [], downloads)
          : const <String>{},
      entries,
    );
    if (layout.sources.isEmpty) {
      return Center(
        child: Text(
          s.Turn_On_Source_Name(
            _filterSourceLabel(context, widget.sourceFilter),
          ),
        ),
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: 8),
          sliver: SliverToBoxAdapter(
            child: _centered(
              _SearchFilterBar(
                sourceFilter: widget.sourceFilter,
                durationFilter: widget.durationFilter,
              ),
            ),
          ),
        ),
        for (final block in layout.blocks) ...[
          SliverToBoxAdapter(
            child: _centered(_buildHeader(context, block)),
          ),
          if (block.skipped)
            SliverToBoxAdapter(
              child: _centered(_statusText(s.Skipped_While_Offline)),
            )
          else if (block.error != null)
            SliverToBoxAdapter(
              child: _centered(_statusText(block.error!)),
            )
          else if (block.items.isEmpty && block.pending)
            SliverToBoxAdapter(
              child: _centered(
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              ),
            )
          else if (block.items.isEmpty)
            SliverToBoxAdapter(
              child: _centered(
                _statusText(
                  block.originalItems.isEmpty
                      ? s.No_Matches_In(_sourceLabel(context, block.source))
                      : s.No_Matches_With_Filters(
                          _sourceLabel(context, block.source),
                        ),
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: block.items.length,
              itemBuilder: (context, index) {
                final item = block.items[index];
                return _centered(
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 1,
                      horizontal: 4,
                    ),
                    child: isPlayableSearchResult(item)
                        ? _ReactiveSongTile(item: item, source: block.source)
                        : _UnifiedBrowseTile(item: item),
                  ),
                );
              },
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
      ],
    );
  }
}

class _ReactiveSongTile extends StatelessWidget {
  const _ReactiveSongTile({required this.item, required this.source});

  final Map<String, dynamic> item;
  final SearchSource source;

  @override
  Widget build(BuildContext context) {
    if (source != SearchSource.streaming) {
      return _UnifiedSongTile(item: item, source: source);
    }
    return ValueListenableBuilder<List<Map>>(
      valueListenable: GetIt.I<DownloadManager>().downloadsNotifier,
      builder: (context, _, _) => _UnifiedSongTile(item: item, source: source),
    );
  }
}
