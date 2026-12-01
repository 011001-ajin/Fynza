enum DashboardChartOption {
  spendingOverview('Spending overview'),
  dailySpending('Daily spending heatmap'),
  monthlyCashFlow('Income vs expenses'),
  expenseTrend('Expense trend'),
  categoryBreakdown('Spending by category'),
  weekdaySpending('Spending by weekday'),
  dailySpendingPattern('Daily spending pattern'),
  budgetUtilization('Budget utilization');

  const DashboardChartOption(this.label);

  final String label;

  static DashboardChartOption fromName(String? value) {
    return DashboardChartOption.values.firstWhere(
      (option) => option.name == value,
      orElse: () => DashboardChartOption.spendingOverview,
    );
  }
}
