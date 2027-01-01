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
import 'package:gyawun/utils/download_actions.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

part 'widgets/search_recent_searches_view.dart';
part 'widgets/search_filter_bar.dart';
part 'widgets/search_results_view.dart';
part 'widgets/search_song_tile.dart';
part 'widgets/search_browse_tile.dart';
part 'widgets/search_list_tile.dart';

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
          const _SearchTypeBar(),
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
                    onChanged: () {
                      if (mounted) setState(() {});
                    },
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
