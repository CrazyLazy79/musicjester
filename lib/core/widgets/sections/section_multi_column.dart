import 'dart:math';

import 'package:expandable_page_view/expandable_page_view.dart';
import 'package:flutter/material.dart';
import 'package:gyawun/core/widgets/tiles/section_list_tile.dart';

class SectionMultiColumn extends StatefulWidget {
  const SectionMultiColumn({super.key, required this.items, this.maxItem});

  final List items;
  final int? maxItem;

  @override
  State<SectionMultiColumn> createState() => _SectionMultiColumnState();
}

class _SectionMultiColumnState extends State<SectionMultiColumn> {
  late PageController controller;
  bool _initialized = false;
  double _viewportFraction = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width;
    final viewport = width <= 0
        ? 1.0
        : max(1.0, min(450.0, width - 50)) / width;
    if (!_initialized) {
      controller = PageController(viewportFraction: viewport);
      _viewportFraction = viewport;
      _initialized = true;
      return;
    }
    if ((viewport - _viewportFraction).abs() < 0.0001) return;
    final previous = controller;
    final page = previous.hasClients
        ? (previous.page ?? previous.initialPage.toDouble())
        : previous.initialPage.toDouble();
    controller = PageController(
      viewportFraction: viewport,
      initialPage: page.round(),
    );
    _viewportFraction = viewport;
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final num = max(
      1,
      widget.maxItem ?? (widget.items.length <= 5 ? widget.items.length : 4),
    );
    var pages = widget.items.length ~/ num;
    pages = (pages * num) < widget.items.length ? pages + 1 : pages;
    return ExpandablePageView.builder(
      controller: controller,
      padEnds: false,
      itemCount: pages,
      itemBuilder: (context, index) {
        int start = index * num;
        int end = start + num;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: widget.items
                .sublist(start, min(end, widget.items.length))
                .indexed
                .map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 1,
                      horizontal: 4,
                    ),
                    child: SectionListTile(
                      item: entry.$2,
                      isFirst: entry.$1 == 0,
                      isLast:
                          entry.$1 == (num - 1) ||
                          entry.$2 == widget.items.last,
                    ),
                  );
                })
                .toList(),
          ),
        );
      },
    );
  }
}
