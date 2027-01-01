part of '../search_page.dart';

class _SearchTypeBar extends StatefulWidget {
  const _SearchTypeBar();

  @override
  State<_SearchTypeBar> createState() => _SearchTypeBarState();
}

class _SearchTypeBarState extends State<_SearchTypeBar> {
  String _label(BuildContext context, SearchTypeFilter value) {
    final s = S.of(context);
    return switch (value) {
      SearchTypeFilter.all => s.All_Types,
      SearchTypeFilter.songs => s.Songs,
      SearchTypeFilter.artists => s.Artists,
      SearchTypeFilter.albums => s.Albums,
      SearchTypeFilter.videos => s.Videos,
      SearchTypeFilter.downloaded => s.Downloaded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        final cubit = context.read<SearchCubit>();
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Tooltip(
                message: s.Filter_By_Type,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<SearchTypeFilter>(
                      key: const ValueKey('search-filter-type'),
                      value: cubit.typeFilter,
                      isDense: true,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(8),
                      items: [
                        for (final option in SearchTypeFilter.values)
                          DropdownMenuItem<SearchTypeFilter>(
                            value: option,
                            child: Text(
                              _label(context, option),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (option) {
                        if (option == null) return;
                        cubit.setTypeFilter(option);
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchFilterBar extends StatelessWidget {
  const _SearchFilterBar({
    required this.sourceFilter,
    required this.durationFilter,
  });

  final SearchSourceFilter sourceFilter;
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
