import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/category.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/category_picker_sheet.dart';

class BudgetFormResult {
  final int categoryId;
  final int amountLimitCents;

  const BudgetFormResult({
    required this.categoryId,
    required this.amountLimitCents,
  });
}

class BudgetFormScreen extends ConsumerStatefulWidget {
  final List<Category> availableCategories;
  final List<int> recentCategoryIds;
  final Set<int> budgetedCategoryIds;
  final int? initialCategoryId;
  final int? initialLimitCents;

  const BudgetFormScreen({
    super.key,
    required this.availableCategories,
    this.recentCategoryIds = const [],
    this.budgetedCategoryIds = const {},
    this.initialCategoryId,
    this.initialLimitCents,
  });

  @override
  ConsumerState<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends ConsumerState<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _amountController = TextEditingController(
      text: widget.initialLimitCents != null && widget.initialLimitCents! > 0
          ? CurrencyFormatter.centsToDecimalString(widget.initialLimitCents!)
          : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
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
    });
  }

  Future<void> _openCategorySheet(List<Category> orderedCategories) async {
    final pickedId = await showCategoryPickerSheet(
      context: context,
      categories: orderedCategories,
      selectedCategoryId: _selectedCategoryId,
      markedCategoryIds: widget.budgetedCategoryIds,
      markedLabel: 'Budgeted',
      title: 'Choose budget category',
    );
    if (pickedId != null) {
      _selectCategory(pickedId);
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      HapticFeedback.mediumImpact();
      final cents = CurrencyFormatter.parseToCents(_amountController.text);
      Navigator.of(context).pop(
        BudgetFormResult(
          categoryId: _selectedCategoryId!,
          amountLimitCents: cents,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);
    final isEditing = widget.initialLimitCents != null;
    final categories = widget.availableCategories;

    final orderedIds = <int>{};
    final recentCategories = <Category>[];
    for (final id in widget.recentCategoryIds) {
      for (final category in categories) {
        if (category.id == id && orderedIds.add(category.id)) {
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

    // Order unbudgeted categories ahead of already-budgeted ones
    final unbudgetedOrdered = <Category>[
      ...recentCategories.where(
        (category) => !widget.budgetedCategoryIds.contains(category.id),
      ),
      ...categories.where(
        (category) =>
            !widget.budgetedCategoryIds.contains(category.id) &&
            !recentCategories.any((recent) => recent.id == category.id),
      ),
    ];
    final budgetedOrdered = <Category>[
      ...recentCategories.where(
        (category) => widget.budgetedCategoryIds.contains(category.id),
      ),
      ...categories.where(
        (category) =>
            widget.budgetedCategoryIds.contains(category.id) &&
            !recentCategories.any((recent) => recent.id == category.id),
      ),
    ];
    final orderedCategories = [...unbudgetedOrdered, ...budgetedOrdered];

    final quickPickBase = unbudgetedOrdered.isNotEmpty
        ? unbudgetedOrdered
        : orderedCategories;
    final quickPicks = <Category>[
      ?selectedCategory,
      ...quickPickBase.where((c) => c.id != _selectedCategoryId),
    ].take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit budget' : 'New budget'),
        actions: [
          IconButton(
            tooltip: isEditing ? 'Save changes' : 'Save budget',
            icon: const Icon(Icons.check_rounded),
            onPressed: _submit,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: FadingScrollBoundary(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.initialCategoryId == null) ...[
                  Text(
                    'Category',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    key: const Key('budget_category_selector'),
                    color: selectedCategory != null
                        ? theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.45,
                          )
                        : theme.colorScheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: selectedCategory != null
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: selectedCategory != null ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: orderedCategories.isEmpty
                          ? null
                          : () => _openCategorySheet(orderedCategories),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: selectedCategory != null
                                    ? Color(
                                        selectedCategory.color,
                                      ).withValues(alpha: 0.18)
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: selectedCategory != null
                                  ? CategoryIcon(
                                      iconKey: selectedCategory.icon,
                                      colorValue: selectedCategory.color,
                                      size: 22,
                                    )
                                  : Icon(
                                      Icons.category_outlined,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedCategory?.name ??
                                        'Select a category',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: selectedCategory != null
                                          ? theme.colorScheme.onSurface
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    selectedCategory != null
                                        ? (widget.budgetedCategoryIds.contains(
                                                selectedCategory.id,
                                              )
                                              ? 'Already budgeted • Tap to change'
                                              : 'Tap to change category')
                                        : 'Tap to browse all categories',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (quickPicks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      unbudgetedOrdered.isNotEmpty &&
                              widget.budgetedCategoryIds.isNotEmpty
                          ? 'Suggested unbudgeted'
                          : (recentCategories.isEmpty
                                ? 'Quick picks'
                                : 'Recent'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: quickPicks.map((category) {
                        return _BudgetCategoryChip(
                          category: category,
                          isSelected: _selectedCategoryId == category.id,
                          onPressed: () => _selectCategory(category.id),
                        );
                      }).toList(),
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
                  const SizedBox(height: 28),
                ] else if (selectedCategory != null) ...[
                  Text(
                    'Category',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: CategoryIcon(
                        iconKey: selectedCategory.icon,
                        colorValue: selectedCategory.color,
                        size: 28,
                      ),
                      title: Text(
                        selectedCategory.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text('Monthly category budget'),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Monthly Limit Field
                Text(
                  'Monthly Limit',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.1,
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
                const SizedBox(height: 12),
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
                const SizedBox(height: 36),

                // Save Budget Button
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: Text(isEditing ? 'Save changes' : 'Save budget'),
                  ),
                ),
                const SizedBox(height: 24),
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
