part of '../search_page.dart';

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
                    if (!context.mounted) return;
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
