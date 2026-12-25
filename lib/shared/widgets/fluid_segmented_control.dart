import 'package:flutter/material.dart';

class FluidSegmentedControl<T> extends StatelessWidget {
  final List<T> items;
  final T? selectedItem;
  final ValueChanged<T> onSelectedItemChanged;
  final String Function(T item) labelBuilder;
  final IconData? Function(T item)? iconBuilder;
  final EdgeInsetsGeometry padding;
  final bool enableSwipeNavigation;

  const FluidSegmentedControl({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onSelectedItemChanged,
    required this.labelBuilder,
    this.iconBuilder,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    this.enableSwipeNavigation = true,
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
        onHorizontalDragEnd: !enableSwipeNavigation || items.length < 2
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
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: segmentWidth,
                          child: _SlidingSelectionIndicator(
                            targetOffset: segmentWidth * selectedIndex,
                            color: colors.primaryContainer,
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
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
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

class _SlidingSelectionIndicator extends StatefulWidget {
  final double targetOffset;
  final Color color;

  const _SlidingSelectionIndicator({
    required this.targetOffset,
    required this.color,
  });

  @override
  State<_SlidingSelectionIndicator> createState() =>
      _SlidingSelectionIndicatorState();
}

class _SlidingSelectionIndicatorState extends State<_SlidingSelectionIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _startOffset;
  late double _endOffset;

  @override
  void initState() {
    super.initState();
    _startOffset = widget.targetOffset;
    _endOffset = widget.targetOffset;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1,
    );
  }

  double get _currentOffset => Tween<double>(
    begin: _startOffset,
    end: _endOffset,
  ).transform(Curves.easeOutCubic.transform(_controller.value));

  @override
  void didUpdateWidget(covariant _SlidingSelectionIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetOffset == widget.targetOffset) return;
    _startOffset = _currentOffset;
    _endOffset = widget.targetOffset;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    builder: (context, child) => Transform.translate(
      offset: Offset(_currentOffset, 0),
      child: child,
    ),
  );
}
