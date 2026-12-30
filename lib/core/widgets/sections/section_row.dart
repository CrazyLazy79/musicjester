import 'package:flutter/material.dart';
import 'package:gyawun/core/widgets/tiles/section_row_tile.dart';

class SectionRow extends StatelessWidget {
  const SectionRow({super.key,required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        height: 232,
        child: ListView.separated(
          addAutomaticKeepAlives: false,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = items[index];

            return SectionRowTile(item: item);
          },
        ),
      );
  }
}