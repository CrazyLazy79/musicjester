import 'package:flutter/material.dart';

class ExpressiveListGroupScope extends InheritedWidget {
  const ExpressiveListGroupScope({super.key, required super.child});

  static ExpressiveListGroupScope? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ExpressiveListGroupScope>();
  }

  @override
  bool updateShouldNotify(ExpressiveListGroupScope oldWidget) => false;
}

class ExpressiveListGroup extends StatelessWidget {
  final List<Widget> children;
  final String? title;
  final Widget? header;

  const ExpressiveListGroup({
    super.key,
    required this.children,
    this.title,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(8);

    Widget? headerWidget = header;

    if (headerWidget == null && title != null) {
      headerWidget = Padding(
        padding: const EdgeInsets.only(left: 12, bottom: 8, top: 16),
        child: Text(
          title!,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ?headerWidget,

        ExpressiveListGroupScope(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: borderRadius,
            ),
            clipBehavior: Clip.hardEdge,
            child: Column(children: _buildChildrenWithDividers(context)),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildChildrenWithDividers(BuildContext context) {
    final List<Widget> items = [];
    final colorScheme = Theme.of(context).colorScheme;

    for (int i = 0; i < children.length; i++) {
      items.add(children[i]);

      // Add Divider if not the last item
      if (i < children.length - 1) {
        items.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: 64,
            endIndent: 12,
            color: colorScheme.onSurface.withValues(alpha: 0.06),
          ),
        );
      }
    }
    return items;
  }
}
