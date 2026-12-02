import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/constants/capture_constants.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/navigation/app_route_names.dart';
import '../../../../shared/providers/global_month_provider.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../../shared/widgets/month_selector.dart';
import '../../../../shared/widgets/transaction_tile.dart';
import '../view_models/dashboard_notifier.dart';
import '../widgets/dashboard_chart.dart';
import '../widgets/summary_cards.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback? onNavigateToTransactions;
  final VoidCallback? onNavigateToStats;

  const DashboardScreen({
    super.key,
    this.onNavigateToTransactions,
    this.onNavigateToStats,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dashboardState = ref.watch(dashboardNotifierProvider);
    final selectedMonth = ref.watch(globalMonthProvider);
    final monthNotifier = ref.read(globalMonthProvider.notifier);
    final currency = ref.watch(selectedCurrencyProvider);
    final appearance = ref.watch(appearancePreferencesProvider);

    final summary = dashboardState.summary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          if (CaptureConstants.isEnabled &&
              (summary.autoCaptureEnabled || summary.pendingCaptureCount > 0))
            IconButton(
              tooltip: 'Capture Inbox',
              icon: Badge(
                isLabelVisible: summary.pendingCaptureCount > 0,
                label: Text('${summary.pendingCaptureCount}'),
                backgroundColor: AppTheme.expenseAccent,
                child: const Icon(Icons.inbox_outlined),
              ),
              onPressed: () {
                Navigator.of(
                  context,
                ).pushNamed<void>(AppRouteNames.captureInbox);
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: MonthSelector(
            selectedDate: selectedMonth,
            onPrevious: monthNotifier.previousMonth,
            onNext: monthNotifier.nextMonth,
          ),
        ),
      ),
      body: dashboardState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                if (CaptureConstants.isEnabled && summary.autoCaptureEnabled) {
                  await ref
                      .read(dashboardNotifierProvider.notifier)
                      .refreshCaptureQueue();
                }
              },
              child: FadingScrollBoundary(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!appearance.hasAnyDashboardSection)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.dashboard_customize_outlined,
                                  size: 36,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'All dashboard sections are hidden',
                                  style: theme.textTheme.titleMedium,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Enable cards and charts in Settings → Appearance.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Friendly Greeting Header
                      if (appearance.showDashboardHeader) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your finances at a glance',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? theme.colorScheme.onSurfaceVariant
                                        : AppTheme.textTaupe,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Financial Overview',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Financial Overview Cards (Net Balance + Blush Expense & Mint Income)
                      if (appearance.hasAnyDashboardSummaryCard) ...[
                        SummaryCards(
                          totalIncomeCents: summary.totalIncomeCents,
                          totalExpenseCents: summary.totalExpenseCents,
                          netBalanceCents: summary.netBalanceCents,
                          showNetBalance: appearance.showDashboardNetBalance,
                          showExpense: appearance.showDashboardExpense,
                          showIncome: appearance.showDashboardIncome,
                        ),
                        const SizedBox(height: 20),
                      ],

                      if (appearance.showDashboardSpendingChart) ...[
                        DashboardChart(
                          option: appearance.dashboardChartOption,
                          spendings: summary.categorySpendings,
                          totalExpenseCents: summary.totalExpenseCents,
                          onDetails: () {
                            Navigator.of(context).pushNamed<void>(
                              AppRouteNames.spendingBreakdown,
                              arguments: SpendingBreakdownRouteArgs(
                                spendings: summary.categorySpendings,
                                totalExpenseCents: summary.totalExpenseCents,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                      ],

                      if (appearance.hasAnyDashboardQuickAccess) ...[
                        Column(
                          children: [
                            if (appearance.showDashboardBudgets)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: const Icon(Icons.pie_chart_outline),
                                  title: const Text('Budgets'),
                                  subtitle: Text(
                                    'Monthly limit: ${CurrencyFormatter.formatCents(summary.totalBudgetedCents, currency)}',
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => Navigator.of(
                                    context,
                                  ).pushNamed<void>(AppRouteNames.budget),
                                ),
                              ),
                            if (appearance.showDashboardCategories)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: const Icon(Icons.category_outlined),
                                  title: const Text('Categories'),
                                  subtitle: Text(
                                    '${summary.expenseCategoryCount} expense categories • ${summary.incomeCategoryCount} income categories',
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => Navigator.of(
                                    context,
                                  ).pushNamed<void>(AppRouteNames.categories),
                                ),
                              ),
                            if (appearance.showDashboardTransactionsShortcut)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.receipt_long_outlined,
                                  ),
                                  title: const Text('Transactions'),
                                  subtitle: const Text('View all transactions'),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: onNavigateToTransactions,
                                ),
                              ),
                            if (appearance.showDashboardStatsShortcut)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: const Icon(Icons.insights_outlined),
                                  title: const Text('Stats'),
                                  subtitle: const Text(
                                    'View spending insights',
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: onNavigateToStats,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],

                      if (appearance.showDashboardRecentTransactions) ...[
                        // Recent Transactions Header
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Recent transactions',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (onNavigateToTransactions != null)
                              TextButton(
                                onPressed: onNavigateToTransactions,
                                style: TextButton.styleFrom(
                                  foregroundColor: theme.colorScheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(48, 48),
                                ),
                                child: const Text('View all'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Recent Transactions List or Warm Empty State
                        if (summary.recentTransactions.isEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 32,
                              horizontal: 16,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? theme.colorScheme.surfaceContainerLow
                                  : AppTheme.cardWhite,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? theme.colorScheme.outlineVariant
                                          .withValues(alpha: 0.25)
                                    : AppTheme.borderCream,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryAmber.withValues(
                                      alpha: isDark ? 0.2 : 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.savings_outlined,
                                    color: AppTheme.primaryAmber,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No transactions yet.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? theme.colorScheme.onSurface
                                        : AppTheme.textCharcoal,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap + below to add your first transaction',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? theme.colorScheme.onSurfaceVariant
                                        : AppTheme.textTaupe,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: summary.recentTransactions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = summary.recentTransactions[index];
                              return TransactionTile(
                                item: item,
                                onTap: () {
                                  Navigator.of(context).pushNamed<void>(
                                    AppRouteNames.transactionForm,
                                    arguments: TransactionFormRouteArgs(
                                      initial: item,
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
