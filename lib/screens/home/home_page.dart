import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/internet_guard.dart';
import 'package:gyawun/core/utils/service_locator.dart';
import 'package:gyawun/screens/home/cubit/home_cubit.dart';
import 'package:gyawun/core/widgets/section_item.dart';
import 'package:gyawun/screens/home/widgets/chips_row.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:m3e_collection/m3e_collection.dart';

import '../../generated/l10n.dart';
import '../../utils/adaptive_widgets/adaptive_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(sl(), settings: sl<SettingsManager>())..fetch(),
      child: _HomePage(),
    );
  }
}

class _HomePage extends StatefulWidget {
  const _HomePage();

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_scrollListener);
  }

  Future<void> _scrollListener() async {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent) {
      await context.read<HomeCubit>().fetchNext();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InternetGuard(
      onConnectivityRestored: context.read<HomeCubit>().fetch,
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: AppBar().preferredSize,
          child: AppBar(
            automaticallyImplyLeading: false,
            title: Material(
              color: Colors.transparent,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth > 400
                              ? (400)
                              : constraints.maxWidth,
                        ),
                        child: AdaptiveTextField(
                          onTap: () => context.go('/search'),
                          readOnly: true,
                          keyboardType: TextInputType.text,
                          maxLines: 1,
                          autofocus: false,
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
                          prefix: Icon(AdaptiveIcons.search),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            centerTitle: false,
          ),
        ),
        body: ExpressiveRefreshIndicator(
          onRefresh: context.read<HomeCubit>().refresh,
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              switch (state) {
                case HomeLoading():
                  return Center(child: LoadingIndicatorM3E());
                case HomeError():
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            S.of(context).Could_Not_Load_Page,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context.read<HomeCubit>().fetch(),
                            child: Text(S.of(context).Retry),
                          ),
                        ],
                      ),
                    ),
                  );
                case HomeSuccess():
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    controller: _scrollController,
                    child: SafeArea(
                      child: Column(
                        children: [
                          ChipsRow(chips: state.chips),
                          Column(
                            children: [
                              ...state.sections.map((section) {
                                final country = section is Map
                                    ? section['countrySection']
                                    : null;
                                if (country is String) {
                                  return SectionItem(
                                    section: {
                                      ...section,
                                      'title': S
                                          .of(context)
                                          .Music_From_Country(country),
                                    },
                                  );
                                }
                                return SectionItem(section: section);
                              }),
                              if (!state.loadingMore &&
                                  state.continuation != null)
                                const SizedBox(height: 50),
                              if (state.loadingMore)
                                const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: ExpressiveLoadingIndicator(),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}
