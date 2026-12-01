import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/category.dart';
import '../../../../shared/widgets/category_icon.dart';

class BudgetFormResult {
  final int categoryId;
  final int amountLimitCents;

  const BudgetFormResult({
    required this.categoryId,
    required this.amountLimitCents,
  });
}

class BudgetFormSheet extends ConsumerStatefulWidget {
  final List<Category> availableCategories;
  final List<int> recentCategoryIds;
  final int? initialCategoryId;
  final int? initialLimitCents;

  const BudgetFormSheet({
    super.key,
    required this.availableCategories,
    this.recentCategoryIds = const [],
    this.initialCategoryId,
    this.initialLimitCents,
  });

  static Future<BudgetFormResult?> show({
    required BuildContext context,
    required List<Category> availableCategories,
    required List<int> recentCategoryIds,
    int? initialCategoryId,
    int? initialLimitCents,
  }) {
    final theme = Theme.of(context);
    return showModalBottomSheet<BudgetFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: BudgetFormSheet(
          availableCategories: availableCategories,
          recentCategoryIds: recentCategoryIds,
          initialCategoryId: initialCategoryId,
          initialLimitCents: initialLimitCents,
        ),
      ),
    );
  }

  @override
  ConsumerState<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _categorySearchController;
  int? _selectedCategoryId;
  bool _isCategoryListExpanded = false;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _amountController = TextEditingController(
      text: widget.initialLimitCents != null && widget.initialLimitCents! > 0
          ? CurrencyFormatter.centsToDecimalString(widget.initialLimitCents!)
          : '',
    );
    _categorySearchController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categorySearchController.dispose();
    super.dispose();
  }

  void _addAmount(int unitIncrement) {
    final currentCents = CurrencyFormatter.parseToCents(_amountController.text);
    final newCents = currentCents + (unitIncrement * 100);
    _amountController.text = CurrencyFormatter.centsToDecimalString(newCents);
  }

  void _selectCategory(int categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
      _isCategoryListExpanded = false;
      _categorySearchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);
    final isEditing = widget.initialLimitCents != null;
    final categories = widget.availableCategories;
    final recentCategories = <Category>[];
    for (final id in widget.recentCategoryIds) {
      for (final category in categories) {
        if (category.id == id) {
          recentCategories.add(category);
          break;
        }
      }
    }
    final selectedCategories = categories
        .where((category) => category.id == _selectedCategoryId)
        .toList();
    final selectedCategory = selectedCategories.isEmpty
        ? null
        : selectedCategories.first;
    final orderedRecent = [
      ?selectedCategory,
      ...recentCategories.where(
        (category) => category.id != _selectedCategoryId,
      ),
    ];
    final visibleRecent =
        (orderedRecent.isNotEmpty ? orderedRecent : categories)
            .take(3)
            .toList();
    final visibleRecentIds = visibleRecent
        .map((category) => category.id)
        .toSet();
    final query = _categorySearchController.text.trim().toLowerCase();
    final moreCategories = categories.where((category) {
      if (query.isNotEmpty) {
        return category.name.toLowerCase().contains(query);
      }
      return !visibleRecentIds.contains(category.id);
    }).toList();

    return FadingScrollBoundary(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.35,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        isEditing
                            ? Icons.edit_note_rounded
                            : Icons.account_balance_wallet_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing ? 'Edit Budget' : 'Set New Budget',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Set a monthly spending limit',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Category Picker
                if (widget.initialCategoryId == null) ...[
                  Text(
                    'Category',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (visibleRecent.isNotEmpty) ...[
                    Text(
                      recentCategories.isEmpty ? 'Categories' : 'Recent',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: visibleRecent.map((category) {
                        return _BudgetCategoryChip(
                          category: category,
                          isSelected: _selectedCategoryId == category.id,
                          onPressed: () => _selectCategory(category.id),
                        );
                      }).toList(),
                    ),
                    if (categories.length > visibleRecent.length)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _isCategoryListExpanded =
                                  !_isCategoryListExpanded;
                              if (!_isCategoryListExpanded) {
                                _categorySearchController.clear();
                              }
                            });
                          },
                          icon: AnimatedRotation(
                            turns: _isCategoryListExpanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: const Icon(Icons.expand_more_rounded),
                          ),
                          label: Text(
                            _isCategoryListExpanded
                                ? 'Less'
                                : 'More (${categories.length - visibleRecent.length})',
                          ),
                        ),
                      ),
                    ClipRect(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          reverseDuration: const Duration(milliseconds: 140),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, -0.025),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: _isCategoryListExpanded
                              ? Column(
                                  key: const ValueKey(
                                    'expanded_budget_categories',
                                  ),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    TextField(
                                      key: const Key(
                                        'budget_category_search_field',
                                      ),
                                      controller: _categorySearchController,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        hintText: 'Search categories',
                                        prefixIcon: const Icon(
                                          Icons.search_rounded,
                                        ),
                                        suffixIcon: query.isEmpty
                                            ? null
                                            : IconButton(
                                                tooltip: 'Clear search',
                                                onPressed: () {
                                                  _categorySearchController
                                                      .clear();
                                                  setState(() {});
                                                },
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    if (moreCategories.isEmpty)
                                      Text(
                                        'No matching categories.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      )
                                    else
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: moreCategories.map((
                                          category,
                                        ) {
                                          final isSelected =
                                              _selectedCategoryId ==
                                              category.id;
                                          return _BudgetCategoryChip(
                                            category: category,
                                            isSelected: isSelected,
                                            onPressed: () =>
                                                _selectCategory(category.id),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                )
                              : const SizedBox(
                                  key: ValueKey('collapsed_budget_categories'),
                                  width: double.infinity,
                                ),
                        ),
                      ),
                    ),
                  ],
                  FormField<int>(
                    validator: (_) => _selectedCategoryId == null
                        ? 'Please select a category'
                        : null,
                    builder: (field) => field.hasError
                        ? Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              field.errorText!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 24),
                ],

                // Amount Field
                Text(
                  'Monthly Limit',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixText: '${currency.symbol} ',
                    prefixStyle: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a limit';
                    }
                    final cents = CurrencyFormatter.parseToCents(val);
                    if (cents <= 0) {
                      return 'Must be greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                // Quick increment chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _QuickBudgetAmountChip(
                        label: '+500',
                        onTap: () => _addAmount(500),
                      ),
                      const SizedBox(width: 8),
                      _QuickBudgetAmountChip(
                        label: '+1,000',
                        onTap: () => _addAmount(1000),
                      ),
                      const SizedBox(width: 8),
                      _QuickBudgetAmountChip(
                        label: '+2,000',
                        onTap: () => _addAmount(2000),
                      ),
                      const SizedBox(width: 8),
                      _QuickBudgetAmountChip(
                        label: '+5,000',
                        onTap: () => _addAmount(5000),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: () {
                            if (_formKey.currentState?.validate() ?? false) {
                              HapticFeedback.mediumImpact();
                              final cents = CurrencyFormatter.parseToCents(
                                _amountController.text,
                              );
                              Navigator.of(context).pop(
                                BudgetFormResult(
                                  categoryId: _selectedCategoryId!,
                                  amountLimitCents: cents,
                                ),
                              );
                            }
                          },
                          child: const Text('Save budget'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetCategoryChip extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final VoidCallback onPressed;

  const _BudgetCategoryChip({
    required this.category,
    required this.isSelected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      avatar: CategoryIcon(
        iconKey: category.icon,
        colorValue: category.color,
        size: 20,
      ),
      label: Text(category.name),
      selected: isSelected,
      selectedColor: theme.colorScheme.primaryContainer,
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: isSelected
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurfaceVariant,
      ),
      onSelected: (selected) {
        if (selected) {
          HapticFeedback.selectionClick();
          onPressed();
        }
      },
    );
  }
}

class _QuickBudgetAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickBudgetAmountChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}
