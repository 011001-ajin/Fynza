import 'package:flutter/material.dart';

class FluidSegmentedControl<T> extends StatelessWidget {
  final List<T> items;
  final T? selectedItem;
  final ValueChanged<T> onSelectedItemChanged;
  final String Function(T item) labelBuilder;
  final IconData? Function(T item)? iconBuilder;
  final EdgeInsetsGeometry padding;

  const FluidSegmentedControl({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onSelectedItemChanged,
    required this.labelBuilder,
    this.iconBuilder,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selectedIndex = items.indexOf(selectedItem as T);

    return Padding(
      padding: padding,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: items.length < 2
            ? null
            : (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity.abs() < 150 || selectedIndex < 0) return;

                final direction = velocity < 0 ? 1 : -1;
                final nextIndex = (selectedIndex + direction)
                    .clamp(0, items.length - 1);
                if (nextIndex != selectedIndex) {
                  onSelectedItemChanged(items[nextIndex]);
                }
              },
        child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: items.isEmpty
            ? const SizedBox.shrink()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final segmentWidth = constraints.maxWidth / items.length;
                  return Stack(
                    children: [
                      if (selectedIndex >= 0)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          left: segmentWidth * selectedIndex,
                          top: 0,
                          bottom: 0,
                          width: segmentWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          for (final item in items)
                            Expanded(
                              child: _buildSegment(
                                context,
                                item,
                                selected: item == selectedItem,
                                selectedColor: colors.onPrimaryContainer,
                                unselectedColor: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
        ),
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context,
    T item, {
    required bool selected,
    required Color selectedColor,
    required Color unselectedColor,
  }) {
    final icon = iconBuilder?.call(item);
    final color = selected ? selectedColor : unselectedColor;
    return Semantics(
      button: true,
      selected: selected,
      label: labelBuilder(item),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelectedItemChanged(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      labelBuilder(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
