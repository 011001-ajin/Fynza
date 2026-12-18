import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../shared/models/appearance_preferences.dart';
import '../../../../shared/models/category.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/fluid_segmented_control.dart';
import '../view_models/categories_notifier.dart';
import 'category_form_screen.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  bool _isIncome = false;

  Future<void> _confirmDelete(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          'Delete "${category.name}" and its associated transactions?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      HapticFeedback.mediumImpact();
      await ref
          .read(categoriesNotifierProvider.notifier)
          .deleteCategory(category.id);
    }
  }

  Future<void> _openCategoryForm({
    required bool isIncome,
    Category? category,
  }) async {
    final result = await Navigator.of(context).push<CategoryFormData>(
      MaterialPageRoute(
        builder: (context) => CategoryFormScreen(
          initialIsIncome: isIncome,
          initialCategory: category,
        ),
      ),
    );

    if (result != null && mounted) {
      final notifier = ref.read(categoriesNotifierProvider.notifier);
      if (category == null) {
        await notifier.addCategory(
          name: result.name,
          icon: result.icon,
          color: result.color,
          isIncome: result.isIncome,
        );
      } else {
        await notifier.updateCategory(
          Category(
            id: category.id,
            name: result.name,
            icon: result.icon,
            color: result.color,
            isIncome: result.isIncome,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesState = ref.watch(categoriesNotifierProvider);
    final appearance = ref.watch(appearancePreferencesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < 150) return;
          final nextIsIncome = velocity < 0;
          if (nextIsIncome != _isIncome) {
            setState(() => _isIncome = nextIsIncome);
          }
        },
        child: Column(
        children: [
          const SizedBox(height: 10),
          // Apple-style Fluid Segmented Control
          FluidSegmentedControl<bool>(
            items: const [false, true],
            selectedItem: _isIncome,
            onSelectedItemChanged: (val) {
              setState(() {
                _isIncome = val;
              });
            },
            labelBuilder: (isInc) => isInc ? 'Income' : 'Expenses',
            iconBuilder: (isInc) => isInc
                ? Icons.arrow_downward_rounded
                : Icons.arrow_upward_rounded,
          ),
          const SizedBox(height: 8),

          // Categories List
          Expanded(
            child: categoriesState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => EmptyState(
                icon: Icons.error_outline,
                title: 'Could not load categories',
                subtitle: 'Try again in a moment.',
                action: FilledButton.tonal(
                  onPressed: () => ref.invalidate(categoriesNotifierProvider),
                  child: const Text('Try again'),
                ),
              ),
              data: (categories) {
                final filtered = categories
                    .where((c) => c.isIncome == _isIncome)
                    .toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.category_outlined,
                    title: 'No Categories Found',
                    subtitle: _isIncome
                        ? 'Add income categories like Salary, Freelance, etc.'
                        : 'Add expense categories like Groceries, Rent, etc.',
                    action: FilledButton.tonalIcon(
                      onPressed: () => _openCategoryForm(isIncome: _isIncome),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Category'),
                    ),
                  );
                }

                if (appearance.categoryViewMode == ScreenViewMode.list) {
                  return FadingScrollBoundary(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final category = filtered[index];
                        return Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            onTap: () => _openCategoryForm(
                              isIncome: _isIncome,
                              category: category,
                            ),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Color(
                                  category.color,
                                ).withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: CategoryIcon(
                                iconKey: category.icon,
                                colorValue: category.color,
                                size: 42,
                              ),
                            ),
                            title: Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              tooltip: 'Delete ${category.name}',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.colorScheme.error,
                              ),
                              onPressed: () => _confirmDelete(category),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }

                return FadingScrollBoundary(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availableWidth = constraints.maxWidth - 32;
                      final requestedColumns = appearance.categoryGridColumns;
                      final crossAxisCount =
                          requestedColumns ==
                              AppearancePreferences.responsiveGridColumns
                          ? (constraints.maxWidth < 340
                                ? 2
                                : (constraints.maxWidth >= 600 ? 4 : 3))
                          : requestedColumns
                                .clamp(
                                  2,
                                  availableWidth < 260
                                      ? 2
                                      : AppearancePreferences
                                            .gridColumnOptions
                                            .last,
                                )
                                .toInt();
                      final spacing = crossAxisCount >= 4 ? 8.0 : 12.0;
                      final itemWidth =
                          (availableWidth - spacing * (crossAxisCount - 1)) /
                          crossAxisCount;
                      final isCompact = crossAxisCount >= 4 || itemWidth < 96;
                      return GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: spacing,
                          childAspectRatio: isCompact ? 0.90 : 1,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final category = filtered[index];
                          final categoryColor = Color(category.color);

                          return Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openCategoryForm(
                                isIncome: _isIncome,
                                category: category,
                              ),
                              child: Stack(
                                children: [
                                  Padding(
                                    padding: EdgeInsets.all(isCompact ? 4 : 6),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: isCompact ? 30 : 40,
                                            height: isCompact ? 30 : 40,
                                            decoration: BoxDecoration(
                                              color: categoryColor.withValues(
                                                alpha: 0.16,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    isCompact ? 10 : 14,
                                                  ),
                                            ),
                                            child: CategoryIcon(
                                              iconKey: category.icon,
                                              colorValue: category.color,
                                              size: 42,
                                            ),
                                          ),
                                          SizedBox(height: isCompact ? 4 : 6),
                                          Text(
                                            category.name,
                                            maxLines: isCompact ? 1 : 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style:
                                                (isCompact
                                                        ? theme
                                                              .textTheme
                                                              .labelSmall
                                                        : theme
                                                              .textTheme
                                                              .labelLarge)
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: isCompact ? 2 : 4,
                                    right: isCompact ? 2 : 4,
                                    child: IconButton(
                                      tooltip: 'Delete ${category.name}',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        color: theme.colorScheme.error,
                                      ),
                                      iconSize: isCompact ? 15 : 20,
                                      visualDensity: VisualDensity.compact,
                                      constraints: BoxConstraints.tightFor(
                                        width: isCompact ? 24 : 32,
                                        height: isCompact ? 24 : 32,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () => _confirmDelete(category),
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
                );
              },
            ),
          ),
        ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'categories_fab',
        onPressed: () => _openCategoryForm(isIncome: _isIncome),
        tooltip: 'Add Category',
        child: const Icon(Icons.add),
      ),
    );
  }
}
