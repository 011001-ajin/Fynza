import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/appearance_preferences.dart';
import '../../../../shared/models/budget_overview.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/providers/global_month_provider.dart';
import '../../../../shared/providers/app_alert_provider.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/month_selector.dart';
import '../../../../shared/widgets/spring_progress_bar.dart';
import '../view_models/budget_notifier.dart';
import '../widgets/budget_card.dart';
import 'budget_form_screen.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  Future<void> _openBudgetForm(
    BuildContext context,
    WidgetRef ref, {
    int? initialCategoryId,
    int? initialLimitCents,
  }) async {
    final budgetState = ref.read(budgetNotifierProvider);
    final expenseCategories = budgetState.categories
        .where((category) => !category.isIncome)
        .toList();

    if (initialCategoryId == null && expenseCategories.isEmpty) {
      ref
          .read(appAlertProvider.notifier)
          .show(
            'Please add an expense category first.',
            tone: AppAlertTone.information,
          );
      return;
    }

    final availableCategories = initialCategoryId != null
        ? budgetState.categories
              .where((category) => category.id == initialCategoryId)
              .toList()
        : expenseCategories;
    final budgetedCategoryIds = budgetState.overviews
        .map((overview) => overview.category.id)
        .toSet();

    final result = await Navigator.of(context).push<BudgetFormResult>(
      MaterialPageRoute<BudgetFormResult>(
        builder: (context) => BudgetFormScreen(
          availableCategories: availableCategories,
          recentCategoryIds: budgetState.recentExpenseCategoryIds,
          budgetedCategoryIds: budgetedCategoryIds,
          initialCategoryId: initialCategoryId,
          initialLimitCents: initialLimitCents,
        ),
      ),
    );

    if (result != null) {
      await ref
          .read(budgetNotifierProvider.notifier)
          .setBudget(
            categoryId: result.categoryId,
            amountLimitCents: result.amountLimitCents,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final budgetState = ref.watch(budgetNotifierProvider);
    final budgetNotifier = ref.read(budgetNotifierProvider.notifier);
    final currency = ref.watch(selectedCurrencyProvider);
    final appearance = ref.watch(appearancePreferencesProvider);
    final selectedMonth = ref.watch(globalMonthProvider);
    final monthNotifier = ref.read(globalMonthProvider.notifier);

    final isOverOverall =
        budgetState.totalSpentCents > budgetState.totalBudgetedCents;
    final overallProgress = budgetState.overallProgress;
    final overallPercent = (overallProgress * 100).toInt();

    Widget buildBudgetCard(
      BudgetOverview item, {
      bool isListLayout = false,
      bool isCompactGrid = false,
    }) {
      return BudgetCard(
        overview: item,
        isListLayout: isListLayout,
        isCompactGrid: isCompactGrid,
        onTap: () => _openBudgetForm(
          context,
          ref,
          initialCategoryId: item.category.id,
          initialLimitCents: item.budget.amountLimit,
        ),
        onDelete: () async {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Delete Budget?'),
              content: Text('Remove budget limit for "${item.category.name}"?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                  ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );

          if (confirm == true) {
            await budgetNotifier.deleteBudget(item.budget.id);
          }
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: MonthSelector(
            selectedDate: selectedMonth,
            onPrevious: monthNotifier.previousMonth,
            onNext: monthNotifier.nextMonth,
          ),
        ),
      ),
      body: budgetState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : FadingScrollBoundary(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overall Total Budget Hero Card
                    if (budgetState.overviews.isNotEmpty) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Total Budget Overview',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                            letterSpacing: -0.1,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          (isOverOverall
                                                  ? AppTheme.expenseAmountColor(
                                                      theme.brightness,
                                                    )
                                                  : theme.colorScheme.primary)
                                              .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isOverOverall
                                          ? 'Over Budget'
                                          : '$overallPercent%',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: isOverOverall
                                                ? AppTheme.expenseAmountColor(
                                                    theme.brightness,
                                                  )
                                                : theme.colorScheme.primary,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Total Spent',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            CurrencyFormatter.formatCents(
                                              budgetState.totalSpentCents,
                                              currency,
                                            ),
                                            style: theme.textTheme.headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color:
                                                      AppTheme.expenseAmountColor(
                                                        theme.brightness,
                                                      ),
                                                  letterSpacing: -0.5,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Total Limit',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            CurrencyFormatter.formatCents(
                                              budgetState.totalBudgetedCents,
                                              currency,
                                            ),
                                            style: theme.textTheme.headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color: theme
                                                      .colorScheme
                                                      .onSurface,
                                                  letterSpacing: -0.5,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SpringProgressBar(
                                value: overallProgress,
                                isOverBudget: isOverOverall,
                                height: 10,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Section Title with count badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Category Budgets',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${budgetState.overviews.length} active',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (appearance.budgetViewMode == ScreenViewMode.grid)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount =
                                appearance.budgetGridColumns ==
                                    AppearancePreferences.responsiveGridColumns
                                ? constraints.maxWidth < 320
                                      ? 1
                                      : (constraints.maxWidth < 620
                                            ? 2
                                            : (constraints.maxWidth < 900
                                                  ? 3
                                                  : 4))
                                : appearance.budgetGridColumns
                                      .clamp(
                                        2,
                                        AppearancePreferences
                                            .gridColumnOptions
                                            .last,
                                      )
                                      .toInt();
                            final spacing = crossAxisCount >= 4 ? 8.0 : 12.0;
                            final itemWidth =
                                (constraints.maxWidth -
                                    spacing * (crossAxisCount - 1)) /
                                crossAxisCount;
                            final isCompactGrid = itemWidth < 150;
                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: spacing,
                                    mainAxisSpacing: spacing,
                                    childAspectRatio: isCompactGrid
                                        ? (crossAxisCount >= 4 ? 0.64 : 0.74)
                                        : 1,
                                  ),
                              itemCount: budgetState.overviews.length,
                              itemBuilder: (context, index) => buildBudgetCard(
                                budgetState.overviews[index],
                                isCompactGrid: isCompactGrid,
                              ),
                            );
                          },
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: budgetState.overviews.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) => buildBudgetCard(
                            budgetState.overviews[index],
                            isListLayout: true,
                          ),
                        ),
                    ] else ...[
                      EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: 'No Budgets Set',
                        subtitle:
                            'Set monthly spending limits for categories to stay on track.',
                        action: FilledButton.tonalIcon(
                          onPressed: () => _openBudgetForm(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('Set Budget'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'budget_fab',
        onPressed: () => _openBudgetForm(context, ref),
        tooltip: 'Set Budget',
        child: const Icon(Icons.add),
      ),
    );
  }
}
