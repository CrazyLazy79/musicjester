import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/utils/music_genres.dart';

class ChipsRow extends StatelessWidget {
  const ChipsRow({super.key, required this.chips});
  final List chips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget chipButton(String label, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(4),
            hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...chips.map(
            (chip) => chipButton(
              chip['title'],
              () => context.go('/chip', extra: chip),
            ),
          ),
          ...homeGenres.map(
            (genre) => chipButton(
              genre.label,
              () => context.go(
                '/chip',
                extra: {
                  'title': genre.label,
                  'endpoint': genre.browseEndpoint,
                  'searchQuery': genre.ytSearchQuery,
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
