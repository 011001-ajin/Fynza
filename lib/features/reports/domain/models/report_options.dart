enum ReportChartOption {
  incomeVsExpenses,
  expenseTrend,
  spendingByCategory,
  weekdaySpending,
  dailySpendingPattern,
  dailySpendingHeatmap,
  budgetUtilization,
}

extension ReportChartOptionDetails on ReportChartOption {
  String get title => switch (this) {
    ReportChartOption.incomeVsExpenses => 'Income vs. expenses',
    ReportChartOption.expenseTrend => 'Expense trend',
    ReportChartOption.spendingByCategory => 'Spending by category',
    ReportChartOption.weekdaySpending => 'Spending by weekday',
    ReportChartOption.dailySpendingPattern => 'Daily spending pattern',
    ReportChartOption.dailySpendingHeatmap => 'Daily spending heatmap',
    ReportChartOption.budgetUtilization => 'Budget utilization',
  };

  String get description => switch (this) {
    ReportChartOption.incomeVsExpenses => 'Compare monthly income and expenses',
    ReportChartOption.expenseTrend => 'See how expenses change over time',
    ReportChartOption.spendingByCategory =>
      'Compare spending across categories',
    ReportChartOption.weekdaySpending => 'Compare average spend by weekday',
    ReportChartOption.dailySpendingPattern =>
      'Compare daily spend with transaction count',
    ReportChartOption.dailySpendingHeatmap =>
      'View daily spending intensity on a calendar',
    ReportChartOption.budgetUtilization =>
      'Compare spending with monthly budget limits',
  };
}

enum ReportColorPalette { mutedSage, softBlue, warmEarth, quietRose }

extension ReportColorPaletteDetails on ReportColorPalette {
  String get label => switch (this) {
    ReportColorPalette.mutedSage => 'Muted sage',
    ReportColorPalette.softBlue => 'Soft blue',
    ReportColorPalette.warmEarth => 'Warm earth',
    ReportColorPalette.quietRose => 'Quiet rose',
  };

  int get accentColorValue => switch (this) {
    ReportColorPalette.mutedSage => 0xFF718F82,
    ReportColorPalette.softBlue => 0xFF718CA6,
    ReportColorPalette.warmEarth => 0xFFAA8069,
    ReportColorPalette.quietRose => 0xFFAA7D83,
  };

  List<int> get chartColorValues => switch (this) {
    ReportColorPalette.mutedSage => const [
      0xFF91AA9B,
      0xFFC9958B,
      0xFF92AFC0,
      0xFFD4BF8E,
      0xFFB3A4C8,
      0xFF9DB8AE,
      0xFFC0A08C,
    ],
    ReportColorPalette.softBlue => const [
      0xFF8DA8C0,
      0xFFC58F8D,
      0xFF8CB2A6,
      0xFFD3B17E,
      0xFFA9A0C9,
      0xFF95B6CC,
      0xFFC3A18F,
    ],
    ReportColorPalette.warmEarth => const [
      0xFFB58D74,
      0xFF8DA594,
      0xFF899FB0,
      0xFFD0B178,
      0xFFA99BB8,
      0xFFB68C88,
      0xFFA4A783,
    ],
    ReportColorPalette.quietRose => const [
      0xFFB98D91,
      0xFF8FA89B,
      0xFF8EA4B9,
      0xFFD0B186,
      0xFFA89BBC,
      0xFF9EB6AD,
      0xFFC0A09A,
    ],
  };
}
