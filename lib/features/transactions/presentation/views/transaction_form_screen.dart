import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/transaction_type.dart';
import '../../../../shared/models/transaction_with_category.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/category_picker_sheet.dart';
import '../../../../shared/widgets/fluid_segmented_control.dart';
import '../../../../shared/models/category.dart';
import '../view_models/transaction_form_notifier.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  final TransactionWithCategory? initial;
  final int? captureIdToConfirm;
  final int? prefilledAmountCents;
  final TransactionType? prefilledType;
  final int? prefilledCategoryId;
  final DateTime? prefilledDate;
  final String? prefilledNote;

  const TransactionFormScreen({
    super.key,
    this.initial,
    this.captureIdToConfirm,
    this.prefilledAmountCents,
    this.prefilledType,
    this.prefilledCategoryId,
    this.prefilledDate,
    this.prefilledNote,
  });

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final initialCents =
        widget.initial?.transaction.amount ?? widget.prefilledAmountCents ?? 0;
    _amountController = TextEditingController(
      text: initialCents > 0
          ? CurrencyFormatter.centsToDecimalString(initialCents)
          : '',
    );
    _noteController = TextEditingController(
      text: widget.initial?.transaction.note ?? widget.prefilledNote ?? '',
    );

    if (widget.initial == null &&
        (widget.prefilledAmountCents != null ||
            widget.prefilledType != null ||
            widget.prefilledCategoryId != null ||
            widget.prefilledDate != null ||
            widget.prefilledNote != null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final notifier = ref.read(
          transactionFormNotifierProvider(widget.initial).notifier,
        );
        if (widget.prefilledAmountCents != null) {
          notifier.setAmount(widget.prefilledAmountCents!);
        }
        if (widget.prefilledType != null) {
          notifier.setType(widget.prefilledType!);
        }
        if (widget.prefilledCategoryId != null) {
          notifier.setCategory(widget.prefilledCategoryId!);
        }
        if (widget.prefilledDate != null) {
          notifier.setDate(widget.prefilledDate!);
        }
        if (widget.prefilledNote != null) {
          notifier.setNote(widget.prefilledNote!);
        }
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onAmountChanged(String val) {
    final cents = CurrencyFormatter.parseToCents(val);
    ref
        .read(transactionFormNotifierProvider(widget.initial).notifier)
        .setAmount(cents);
  }

  void _addAmount(int unitIncrement) {
    final currentCents = CurrencyFormatter.parseToCents(_amountController.text);
    final newCents = currentCents + (unitIncrement * 100);
    _amountController.text = CurrencyFormatter.centsToDecimalString(newCents);
    _onAmountChanged(_amountController.text);
  }

  Future<void> _pickDate(BuildContext context, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref
          .read(transactionFormNotifierProvider(widget.initial).notifier)
          .setDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final formState = ref.watch(
      transactionFormNotifierProvider(widget.initial),
    );
    final formNotifier = ref.read(
      transactionFormNotifierProvider(widget.initial).notifier,
    );
    final categoriesState = formState.categories;
    final currency = ref.watch(selectedCurrencyProvider);

    final isIncome = formState.type == TransactionType.income;
    final amountColor = isIncome
        ? AppTheme.incomeAmountColor(theme.brightness)
        : AppTheme.expenseAmountColor(theme.brightness);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          formState.isEditing ? 'Edit transaction' : 'New transaction',
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < 150) return;
          final nextType = velocity < 0
              ? TransactionType.income
              : TransactionType.expense;
          if (nextType != formState.type) formNotifier.setType(nextType);
        },
        child: FadingScrollBoundary(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fluid Segmented Type Control: Expense / Income
                FluidSegmentedControl<TransactionType>(
                  padding: EdgeInsets.zero,
                  enableSwipeNavigation: false,
                  items: const [
                    TransactionType.expense,
                    TransactionType.income,
                  ],
                  selectedItem: formState.type,
                  onSelectedItemChanged: (type) => formNotifier.setType(type),
                  labelBuilder: (type) => type.isExpense ? 'Expense' : 'Income',
                  iconBuilder: (type) => type.isExpense
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                ),
                const SizedBox(height: 20),

                // Hero Optical Amount Display Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? theme.colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          )
                        : theme.colorScheme.surfaceContainerHigh.withValues(
                            alpha: 0.45,
                          ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.08)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.04),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Amount',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _amountController,
                            builder: (context, value, _) {
                              if (value.text.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return IconButton(
                                tooltip: 'Clear amount',
                                onPressed: () {
                                  _amountController.clear();
                                  _onAmountChanged('');
                                },
                                icon: const Icon(Icons.clear),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: amountColor,
                          letterSpacing: -1.0,
                        ),
                        cursorRadius: const Radius.circular(2),
                        decoration: InputDecoration(
                          prefixText: '${currency.symbol} ',
                          prefixStyle: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: amountColor.withValues(alpha: 0.7),
                            letterSpacing: -1.0,
                          ),
                          hintText: '0.00',
                          hintStyle: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurfaceVariant,
                            letterSpacing: -1.0,
                          ),
                        ),
                        onChanged: _onAmountChanged,
                      ),
                      const SizedBox(height: 16),
                      // Quick increment chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            _QuickAmountChip(
                              label: '+50',
                              onTap: () => _addAmount(50),
                            ),
                            const SizedBox(width: 8),
                            _QuickAmountChip(
                              label: '+100',
                              onTap: () => _addAmount(100),
                            ),
                            const SizedBox(width: 8),
                            _QuickAmountChip(
                              label: '+500',
                              onTap: () => _addAmount(500),
                            ),
                            const SizedBox(width: 8),
                            _QuickAmountChip(
                              label: '+1,000',
                              onTap: () => _addAmount(1000),
                            ),
                            const SizedBox(width: 8),
                            _QuickAmountChip(
                              label: '+5,000',
                              onTap: () => _addAmount(5000),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Category Picker
                Text(
                  'Category',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 12),
                categoriesState.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Text('Error loading categories: $err'),
                  data: (categories) {
                    final filtered = categories
                        .where(
                          (c) =>
                              c.isIncome ==
                              (formState.type == TransactionType.income),
                        )
                        .toList();

                    if (filtered.isEmpty) {
                      return Text(
                        'No categories available for this type.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      );
                    }

                    final recentIds = formState.recentCategoryIds;
                    final recentCategories = <Category>[];
                    for (final id in recentIds) {
                      for (final category in filtered) {
                        if (category.id == id) {
                          recentCategories.add(category);
                          break;
                        }
                      }
                    }
                    final selectedCategories = filtered
                        .where(
                          (category) => category.id == formState.categoryId,
                        )
                        .toList();
                    final selectedCategory = selectedCategories.isEmpty
                        ? null
                        : selectedCategories.first;
                    final orderedIds = <int>{};
                    final rankedCategories = <Category>[
                      if (selectedCategory != null &&
                          orderedIds.add(selectedCategory.id))
                        selectedCategory,
                      for (final category in recentCategories)
                        if (orderedIds.add(category.id)) category,
                      for (final category in filtered)
                        if (orderedIds.add(category.id)) category,
                    ];

                    final showMoreTile = rankedCategories.length > 7;
                    final gridCategories = showMoreTile
                        ? rankedCategories.take(7).toList()
                        : rankedCategories;
                    final hiddenCount =
                        rankedCategories.length - gridCategories.length;

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth < 300
                            ? 3
                            : 4;
                        final totalTiles =
                            gridCategories.length + (showMoreTile ? 1 : 0);

                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: totalTiles,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisExtent: 88,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemBuilder: (context, index) {
                            if (showMoreTile &&
                                index == gridCategories.length) {
                              return _MoreCategoryTile(
                                extraCount: hiddenCount,
                                onTap: () async {
                                  final pickedId =
                                      await showCategoryPickerSheet(
                                        context: context,
                                        categories: rankedCategories,
                                        selectedCategoryId:
                                            formState.categoryId,
                                        title: 'Choose category',
                                      );
                                  if (pickedId != null) {
                                    formNotifier.setCategory(pickedId);
                                  }
                                },
                              );
                            }

                            final cat = gridCategories[index];
                            final isSelected = formState.categoryId == cat.id;
                            return _CategoryGridTile(
                              category: cat,
                              isSelected: isSelected,
                              onTap: () => formNotifier.setCategory(cat.id),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Date Picker Card
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Date'),
                    subtitle: Text(DateFormatter.fullDate(formState.date)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickDate(context, formState.date),
                  ),
                ),
                const SizedBox(height: 14),

                // Note Input
                TextField(
                  controller: _noteController,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    letterSpacing: -0.1,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Note (Optional, e.g. Lunch with team)',
                    prefixIcon: Icon(Icons.edit_note_rounded, size: 24),
                  ),
                  onChanged: formNotifier.setNote,
                ),
                const SizedBox(height: 24),

                // Error message if any
                if (formState.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.error.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            formState.errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: formState.isSubmitting
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            final selectedCategoryMatchesType =
                                categoriesState.valueOrNull?.any(
                                  (category) =>
                                      category.id == formState.categoryId &&
                                      category.isIncome == isIncome,
                                ) ??
                                false;
                            if (!selectedCategoryMatchesType) {
                              formNotifier.clearCategory();
                            }
                            final success = await formNotifier.save(
                              captureIdToConfirm: widget.captureIdToConfirm,
                            );
                            if (success && mounted) {
                              HapticFeedback.mediumImpact();
                              navigator.pop(true);
                            }
                          },
                    icon: formState.isSubmitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(formState.isEditing ? Icons.check : Icons.add),
                    label: Text(
                      formState.isEditing ? 'Save changes' : 'Add transaction',
                    ),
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

class _QuickAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAmountChip({required this.label, required this.onTap});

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

class _CategoryGridTile extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryGridTile({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: isSelected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CategoryIcon(
                      iconKey: category.icon,
                      colorValue: category.color,
                      size: 36,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isSelected)
              Positioned(
                top: 5,
                right: 5,
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: colorScheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MoreCategoryTile extends StatelessWidget {
  final int extraCount;
  final VoidCallback onTap;

  const _MoreCategoryTile({required this.extraCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      key: const Key('transaction_more_categories_tile'),
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.grid_view_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'More ($extraCount)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
