import 'package:flutter/material.dart';
import 'package:gyawun/utils/music_genres.dart';

/// Horizontal row of music genre chips.
///
/// Shows selectable chips when [selectable] is true. Otherwise the chips
/// are simple action buttons.
class GenreChipRow extends StatelessWidget {
  const GenreChipRow({
    super.key,
    required this.onGenre,
    this.selectable = false,
    this.selectedTag,
  });

  final void Function(MusicGenre genre) onGenre;
  final bool selectable;
  final String? selectedTag;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: musicGenres.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final genre = musicGenres[index];
          if (!selectable) {
            return ActionChip(
              label: Text(genre.label),
              onPressed: () => onGenre(genre),
            );
          }
          return ChoiceChip(
            label: Text(genre.label),
            selected: selectedTag == genre.tag,
            onSelected: (_) => onGenre(genre),
          );
        },
      ),
    );
  }
}
