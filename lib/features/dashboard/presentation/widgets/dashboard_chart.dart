import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/category_spending.dart';
import '../../../../shared/models/dashboard_chart_option.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../statistics/presentation/view_models/statistics_providers.dart';
import '../../../statistics/presentation/widgets/statistics_chart_cards.dart';
import 'spending_pie_chart.dart';

class DashboardChart extends ConsumerWidget {
  final DashboardChartOption option;
  final List<CategorySpending> spendings;
  final int totalExpenseCents;
  final VoidCallback onDetails;

  const DashboardChart({
    super.key,
    required this.option,
    required this.spendings,
    required this.totalExpenseCents,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(selectedCurrencyProvider);
    final now = DateTime.now();

    if (option == DashboardChartOption.spendingOverview) {
      return SpendingOverviewCard(
        spendings: spendings,
        totalExpenseCents: totalExpenseCents,
        onDetails: onDetails,
      );
    }

    if (option == DashboardChartOption.budgetUtilization) {
      final budgets = ref.watch(
        statisticsBudgetsProvider(DateTime(now.year, now.month)),
      );
      return budgets.when(
        data: (items) =>
            BudgetUtilizationChartCard(budgets: items, currency: currency),
        error: (error, stackTrace) => _DashboardChartError(
          error: error,
          onRetry: () => ref.invalidate(
            statisticsBudgetsProvider(DateTime(now.year, now.month)),
          ),
        ),
        loading: () => const _DashboardChartLoading(),
      );
    }

    final summary = ref.watch(statisticsSummaryProvider(now.year));
    return summary.when(
      data: (data) => switch (option) {
        DashboardChartOption.dailySpending => StatisticsHeatmapCard(
          summary: data,
          currency: currency,
        ),
        DashboardChartOption.monthlyCashFlow => MonthlyCashFlowChartCard(
          summary: data,
          currency: currency,
        ),
        DashboardChartOption.expenseTrend => ExpenseTrendChartCard(
          summary: data,
          currency: currency,
        ),
        DashboardChartOption.categoryBreakdown => CategoryBreakdownChartCard(
          summary: data,
          currency: currency,
        ),
        DashboardChartOption.weekdaySpending => WeekdayRadarChartCard(
          summary: data,
        ),
        DashboardChartOption.dailySpendingPattern => DailySpendScatterChartCard(
          summary: data,
        ),
        DashboardChartOption.spendingOverview ||
        DashboardChartOption.budgetUtilization => throw StateError(
          'Chart option is handled separately',
        ),
      },
      error: (error, stackTrace) => _DashboardChartError(
        error: error,
        onRetry: () => ref.invalidate(statisticsSummaryProvider(now.year)),
      ),
      loading: () => const _DashboardChartLoading(),
    );
  }
}

class _DashboardChartLoading extends StatelessWidget {
  const _DashboardChartLoading();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _DashboardChartError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _DashboardChartError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load dashboard chart'),
                  Text(error.toString(), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
