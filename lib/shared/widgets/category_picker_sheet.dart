import 'package:flutter/material.dart';

import '../models/category.dart';
import 'category_icon.dart';
import 'fading_scroll_boundary.dart';

/// Opens a searchable modal bottom sheet grid to pick a [Category].
Future<int?> showCategoryPickerSheet({
  required BuildContext context,
  required List<Category> categories,
  int? selectedCategoryId,
  Set<int> markedCategoryIds = const {},
  String markedLabel = 'Active',
  String title = 'Choose category',
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CategoryPickerBottomSheet(
      title: title,
      categories: categories,
      selectedCategoryId: selectedCategoryId,
      markedCategoryIds: markedCategoryIds,
      markedLabel: markedLabel,
    ),
  );
}

class _CategoryPickerBottomSheet extends StatefulWidget {
  final String title;
  final List<Category> categories;
  final int? selectedCategoryId;
  final Set<int> markedCategoryIds;
  final String markedLabel;

  const _CategoryPickerBottomSheet({
    required this.title,
    required this.categories,
    this.selectedCategoryId,
    required this.markedCategoryIds,
    required this.markedLabel,
  });

  @override
  State<_CategoryPickerBottomSheet> createState() =>
      _CategoryPickerBottomSheetState();
}

class _CategoryPickerBottomSheetState
    extends State<_CategoryPickerBottomSheet> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.categories
        : widget.categories
              .where((c) => c.name.toLowerCase().contains(query))
              .toList(growable: false);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxGridHeight = MediaQuery.sizeOf(context).height * 0.52;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('category_picker_search_field'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search categories',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxGridHeight),
              child: filtered.isEmpty
                  ? SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          'No matching categories.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : FadingScrollBoundary(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth < 300
                              ? 2
                              : 3;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: filtered.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisExtent: 98,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                ),
                            itemBuilder: (context, index) {
                              final category = filtered[index];
                              final isSelected =
                                  category.id == widget.selectedCategoryId;
                              final isMarked = widget.markedCategoryIds
                                  .contains(category.id);
                              final categoryColor = Color(category.color);

                              return Material(
                                color: isSelected
                                    ? colorScheme.primaryContainer
                                    : colorScheme.surfaceContainerLow,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.outlineVariant,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () =>
                                      Navigator.of(context).pop(category.id),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 8,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 38,
                                                height: 38,
                                                decoration: BoxDecoration(
                                                  color: categoryColor
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(11),
                                                ),
                                                child: CategoryIcon(
                                                  iconKey: category.icon,
                                                  colorValue: category.color,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                category.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: theme
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color: isSelected
                                                          ? colorScheme
                                                                .onPrimaryContainer
                                                          : colorScheme
                                                                .onSurface,
                                                      fontWeight: isSelected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (isMarked && !isSelected)
                                        Positioned(
                                          top: 5,
                                          right: 5,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme
                                                  .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              widget.markedLabel,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    fontSize: 9,
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      if (isSelected)
                                        Positioned(
                                          top: 6,
                                          right: 6,
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            size: 16,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
