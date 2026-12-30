import 'dart:async';
import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/utils/service_locator.dart';
import 'package:gyawun/core/widgets/library_tile.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/search/cubit/search_cubit.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:gyawun/utils/adaptive_widgets/adaptive_widgets.dart';
import 'package:gyawun/utils/bottom_modals.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SearchCubit(sl()),
      child: const _SearchPage(),
    );
  }
}

String _sourceLabel(BuildContext context, SearchSource source) {
  final s = S.of(context);
  return switch (source) {
    SearchSource.local => s.Local_Files,
    SearchSource.downloads => s.Downloads,
    SearchSource.streaming => s.Streaming,
    SearchSource.remote => s.Remote_Servers,
  };
}

String _filterSourceLabel(BuildContext context, SearchSourceFilter value) {
  final s = S.of(context);
  if (value == SearchSourceFilter.all) return s.All_Sources;
  return _sourceLabel(context, value.source!);
}

class _SearchPage extends StatefulWidget {
  const _SearchPage();

  @override
  State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> with WidgetsBindingObserver {
  final TextEditingController _textEditingController = TextEditingController();
  final SuggestionsController _suggestionsController = SuggestionsController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textEditingController.dispose();
    _suggestionsController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (_focusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _suggestionsController.resize();
        }
      });
    }
  }

  Future<void> onSubmit(String query) async {
    if (query.trim() == '') return;
    _focusNode.unfocus();
    await context.read<SearchCubit>().search(query);
  }

  Widget _sourceChips(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        final cubit = context.read<SearchCubit>();
        final enabled = cubit.enabledSources;
        final s = S.of(context);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              for (final source in SearchSource.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    key: ValueKey('search-source-${source.name}'),
                    showCheckmark: false,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_sourceLabel(context, source)),
                        const SizedBox(width: 6),
                        Text(
                          enabled.contains(source) ? s.On : s.Off,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: enabled.contains(source)
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    selected: enabled.contains(source),
                    onSelected: (value) {
                      cubit.setSourceEnabled(source, value);
                      setState(() {});
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const AdaptiveAppBar().preferredSize,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return AdaptiveAppBar(
              title: Material(
                color: Colors.transparent,
                child: Row(
                  children: [
                    Expanded(
                      child: TypeAheadField(
                        focusNode: _focusNode,
                        controller: _textEditingController,
                        suggestionsController: _suggestionsController,
                        suggestionsCallback: (query) =>
                            context.read<SearchCubit>().getSuggestions(query),
                        loadingBuilder: (context) => Container(
                          height: 60,
                          alignment: Alignment.center,
                          child: ExpressiveLoadingIndicator(),
                        ),
                        builder: (context, controller, focusNode) {
                          return AdaptiveTextField(
                            focusNode: focusNode,
                            controller: controller,
                            onSubmitted: onSubmit,
                            onChanged: (value) {
                              if (value.trim().isEmpty) {
                                context.read<SearchCubit>().clearSearch();
                                setState(() {});
                              }
                            },
                            keyboardType: TextInputType.text,
                            maxLines: 1,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            fillColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 2,
                              horizontal: 8,
                            ),
                            borderRadius: BorderRadius.circular(
                              Platform.isWindows ? 4.0 : 35,
                            ),
                            hintText: S.of(context).Search_Gyawun,
                            prefix: constraints.maxWidth > 400
                                ? null
                                : const AdaptiveBackButton(),
                            suffix: IconButton(
                              key: const ValueKey('search-clear-query'),
                              tooltip: S.of(context).Clear_Search,
                              onPressed: () {
                                _textEditingController.clear();
                                context.read<SearchCubit>().clearSearch();
                                setState(() {});
                                _focusNode.requestFocus();
                              },
                              icon: const Icon(FluentIcons.dismiss_24_filled),
                            ),
                          );
                        },
                        decorationBuilder: (context, child) {
                          if (Platform.isWindows) {
                            return Ink(
                              padding: EdgeInsets.zero,
                              decoration: BoxDecoration(
                                color: AdaptiveTheme.of(
                                  context,
                                ).inactiveBackgroundColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: child,
                            );
                          }
                          return Material(
                            elevation: 5,
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(10),
                            child: child,
                          );
                        },
                        itemBuilder: (context, value) {
                          if (value['type'] == 'TEXT') {
                            return AdaptiveListTile(
                              leading: value['isHistory'] != null
                                  ? const Icon(Icons.history)
                                  : null,
                              title: Text(value['query']),
                              onTap: () {
                                setState(() {
                                  _textEditingController.text = value['query'];
                                });
                                onSubmit(value['query']);
                              },
                            );
                          }
                          return _SearchListTile(item: value);
                        },
                        onSelected: (value) => (),
                        hideOnEmpty: true,
                      ),
                    ),
                  ],
                ),
              ),
              automaticallyImplyLeading: constraints.maxWidth <= 400
                  ? false
                  : true,
            );
          },
        ),
      ),
      body: Column(
        children: [
          _sourceChips(context),
          Expanded(
            child: BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) {
                return switch (state) {
                  SearchInitial() => _RecentSearchesView(
                    onSearch: (query) {
                      _textEditingController.text = query;
                      _textEditingController.selection =
                          TextSelection.collapsed(offset: query.length);
                      onSubmit(query);
                    },
                    onChanged: () => setState(() {}),
                  ),
                  SearchLoading() => const Center(child: LoadingIndicatorM3E()),
                  SearchSuccess() => _UnifiedResultsView(
                    results: state.results,
                    sourceFilter: state.sourceFilter,
                    typeFilter: state.typeFilter,
                    durationFilter: state.durationFilter,
                  ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentSearchesView extends StatelessWidget {
  const _RecentSearchesView({required this.onSearch, required this.onChanged});

  final void Function(String query) onSearch;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final recent = context.read<SearchCubit>().recentSearches;
    if (recent.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            S.of(context).Search_Empty_Hint,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          key: const ValueKey('search-recent-list'),
          padding: const EdgeInsets.all(8),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    S.of(context).Recent_Searches,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('search-clear-recent'),
                  tooltip: S.of(context).Clear_Recent_Searches,
                  onPressed: () async {
                    await context.read<SearchCubit>().clearRecentSearches();
                    onChanged();
                  },
                  icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                ),
              ],
            ),
            for (var i = 0; i < recent.length; i++)
              ListTile(
                key: ValueKey('search-recent-$i'),
                dense: true,
                leading: const Icon(Icons.history_rounded),
                title: Text(recent[i]),
                onTap: () => onSearch(recent[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchFilterBar extends StatelessWidget {
  const _SearchFilterBar({
    required this.sourceFilter,
    required this.typeFilter,
    required this.durationFilter,
  });

  final SearchSourceFilter sourceFilter;
  final SearchTypeFilter typeFilter;
  final SearchDurationFilter durationFilter;

  Widget _dropdown<T extends Enum>(
    BuildContext context, {
    required Key key,
    required String tooltip,
    required T value,
    required List<T> values,
    required String Function(T value) label,
    required ValueChanged<T> onChanged,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            key: key,
            value: value,
            isDense: true,
            isExpanded: true,
            borderRadius: BorderRadius.circular(8),
            items: [
              for (final option in values)
                DropdownMenuItem<T>(
                  value: option,
                  child: Text(
                    label(option),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (option) {
              if (option != null) onChanged(option);
            },
          ),
        ),
      ),
    );
  }

  String _typeLabel(BuildContext context, SearchTypeFilter value) {
    final s = S.of(context);
    return switch (value) {
      SearchTypeFilter.all => s.All_Types,
      SearchTypeFilter.songs => s.Songs,
      SearchTypeFilter.videos => s.Videos,
      SearchTypeFilter.downloaded => s.Downloaded,
    };
  }

  String _durationLabel(BuildContext context, SearchDurationFilter value) {
    final s = S.of(context);
    return switch (value) {
      SearchDurationFilter.any => s.Any_Length,
      SearchDurationFilter.under3 => s.Under_3_Minutes,
      SearchDurationFilter.from3to10 => s.From_3_To_10_Minutes,
      SearchDurationFilter.over10 => s.Over_10_Minutes,
    };
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SearchCubit>();
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth < 300
              ? constraints.maxWidth
              : 300.0;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SizedBox(
                width: itemWidth,
                child: _dropdown<SearchSourceFilter>(
                  context,
                  key: const ValueKey('search-filter-source'),
                  tooltip: s.Filter_By_Source,
                  value: sourceFilter,
                  values: SearchSourceFilter.values,
                  label: (value) => _filterSourceLabel(context, value),
                  onChanged: cubit.setSourceFilter,
                ),
              ),
              SizedBox(
                width: itemWidth,
                child: _dropdown<SearchTypeFilter>(
                  context,
                  key: const ValueKey('search-filter-type'),
                  tooltip: s.Filter_By_Type,
                  value: typeFilter,
                  values: SearchTypeFilter.values,
                  label: (value) => _typeLabel(context, value),
                  onChanged: cubit.setTypeFilter,
                ),
              ),
              SizedBox(
                width: itemWidth,
                child: _dropdown<SearchDurationFilter>(
                  context,
                  key: const ValueKey('search-filter-duration'),
                  tooltip: s.Filter_By_Length,
                  value: durationFilter,
                  values: SearchDurationFilter.values,
                  label: (value) => _durationLabel(context, value),
                  onChanged: cubit.setDurationFilter,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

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

class _UnifiedSongTile extends StatelessWidget {
  const _UnifiedSongTile({required this.item, required this.source});

  final Map<String, dynamic> item;
  final SearchSource source;

  bool get _showStreamingMenu =>
      source == SearchSource.streaming && item['videoId'] != null;

  bool get _isDownloaded {
    if (source != SearchSource.streaming) return false;
    final id = item['videoId']?.toString();
    if (id == null || id.isEmpty) return false;
    final download = GetIt.I<DownloadManager>().getDownload(id);
    return download?['status'] == 'DOWNLOADED';
  }

  void _openStreamingMenu(BuildContext context) {
    if (_showStreamingMenu) Modals.showSongBottomModal(context, item);
  }

  String _subtitleText() {
    final subtitle = item['subtitle'];
    if (subtitle != null && subtitle.toString().isNotEmpty) {
      return subtitle.toString();
    }
    final artists = item['artists'];
    if (artists is List) {
      return artists
          .map((artist) => artist is Map ? artist['name'] : artist)
          .where((name) => name != null)
          .join(', ');
    }
    return '';
  }

  Widget? _downloadButton(BuildContext context, String id) {
    if (id.isEmpty) return null;
    final manager = GetIt.I<DownloadManager>();
    final download = manager.getDownload(id);
    final status = download?['status']?.toString();
    if (status == 'DOWNLOADED') return null;
    final s = S.of(context);
    if (status == 'DOWNLOADING' || status == 'QUEUED') {
      return Tooltip(
        message: s.Downloading,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final paused = status == 'PAUSED';
    final failed = status == 'FAILED' || status == 'DELETED';
    return IconButton(
      key: ValueKey('search-download-$id'),
      tooltip: paused
          ? s.Resume_Download
          : failed
          ? s.Download_Failed_Try_Again
          : s.Download,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      iconSize: 20,
      onPressed: () {
        if (paused) {
          unawaited(
            manager.resumeDownload(Map<String, dynamic>.from(download ?? item)),
          );
        } else {
          unawaited(manager.downloadSong(Map<String, dynamic>.from(item)));
        }
      },
      icon: Icon(
        paused
            ? Icons.play_arrow_rounded
            : failed
            ? Icons.refresh_rounded
            : Icons.download_rounded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final subtitle = _subtitleText();
    final id = item['videoId']?.toString() ?? '';
    return LibraryTile(
      onTap: () async {
        await GetIt.I<MediaPlayer>().playSong(Map<String, dynamic>.from(item));
      },
      onLongPress: _showStreamingMenu
          ? () => _openStreamingMenu(context)
          : null,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SongThumbnail(
          song: item,
          height: 48,
          width: 48,
          fit: BoxFit.cover,
        ),
      ),
      title: Text(
        item['title']?.toString() ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
      trailing: _showStreamingMenu
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isDownloaded)
                  Semantics(
                    label: s.Downloaded,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.download_done_rounded,
                            size: 14,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            s.Downloaded,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  _downloadButton(context, id) ?? const SizedBox.shrink(),
                IconButton(
                  tooltip: s.More_Options,
                  onPressed: () => _openStreamingMenu(context),
                  color: theme.colorScheme.onSurfaceVariant,
                  iconSize: 20,
                  icon: const Icon(FluentIcons.more_vertical_24_filled),
                ),
              ],
            )
          : null,
    );
  }
}

class _SearchListTile extends StatelessWidget {
  const _SearchListTile({required this.item});
  final Map item;

  @override
  Widget build(BuildContext context) {
    return AdaptiveListTile(
      onSecondaryTap: () {
        if (item['videoId'] != null) {
          Modals.showSongBottomModal(context, item);
        } else if (item['endpoint'] != null) {
          Modals.showPlaylistBottomModal(context, item);
        }
      },
      onTap: () async {
        if (item['videoId'] != null) {
          await GetIt.I<MediaPlayer>().playSong(Map.from(item));
        } else if (item['endpoint'] != null) {
          context.push('/browse', extra: {'endpoint': item['endpoint']});
        }
      },
      onLongPress: () {
        if (item['videoId'] != null) {
          Modals.showSongBottomModal(context, item);
        } else if (item['endpoint'] != null) {
          Modals.showPlaylistBottomModal(context, item);
        }
      },
      dense: false,
      title: Text(item['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: item['subtitle'] != null
          ? Text(
              item['subtitle'],
              maxLines: 1,
              style: TextStyle(color: Colors.grey.withValues(alpha: 0.9)),
              overflow: TextOverflow.ellipsis,
            )
          : null,
      leading: item['thumbnails'] != null && item['thumbnails'].isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                ['ARTIST', 'PROFILE'].contains(item['type']) ? 30 : 3,
              ),
              child: Image.network(item['thumbnails'].first['url'], width: 50),
            )
          : null,
      trailing: item['videoId'] == null && item['endpoint'] != null
          ? const Icon(CupertinoIcons.chevron_right)
          : null,
    );
  }
}
