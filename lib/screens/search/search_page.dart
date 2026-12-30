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
                        Text(source.label),
                        const SizedBox(width: 6),
                        Text(
                          enabled.contains(source) ? 'On' : 'Off',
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
                            suffix: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _textEditingController.text = '';
                                });
                              },
                              child: const Icon(FluentIcons.dismiss_24_filled),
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
                  SearchInitial() => const SizedBox.shrink(),
                  SearchLoading() => const Center(child: LoadingIndicatorM3E()),
                  SearchSuccess() => _UnifiedResultsView(
                    results: state.results,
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

class _UnifiedResultsView extends StatelessWidget {
  const _UnifiedResultsView({required this.results});
  final UnifiedSearchResults results;

  @override
  Widget build(BuildContext context) {
    final enabled = context.read<SearchCubit>().enabledSources;
    if (enabled.isEmpty) {
      return const Center(child: Text('Turn on a source to search.'));
    }
    final blocks = <Widget>[];
    for (final source in SearchSource.values) {
      if (!enabled.contains(source)) continue;
      final items = results.itemsFor(source);
      final error = results.errorFor(source);
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        source.label,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (items.isNotEmpty) ...[
                      TextButton.icon(
                        key: ValueKey('search-play-all-${source.name}'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => GetIt.I<MediaPlayer>().playAll(
                          items,
                          queueId: 'search:${source.name}',
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Play all'),
                      ),
                      TextButton.icon(
                        key: ValueKey('search-shuffle-${source.name}'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () {
                          final shuffled =
                              items
                                  .map(
                                    (item) => Map<String, dynamic>.from(item),
                                  )
                                  .toList()
                                ..shuffle();
                          GetIt.I<MediaPlayer>().playAll(
                            shuffled,
                            queueId: 'search:${source.name}:shuffle',
                          );
                        },
                        icon: const Icon(Icons.shuffle_rounded, size: 18),
                        label: const Text('Shuffle'),
                      ),
                    ],
                  ],
                ),
              ),
              if (results.isSkipped(source))
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(offlineSkippedMessage),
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
                  child: Text('No matches in ${source.label}.'),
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
          child: Column(children: blocks),
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = _subtitleText();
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
                  Container(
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
                          'Downloaded',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                IconButton(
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
