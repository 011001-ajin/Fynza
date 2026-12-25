import 'dart:convert';

import 'app_font_settings.dart';
import 'app_theme_style.dart';
import 'dashboard_chart_option.dart';

enum ScreenViewMode {
  list('List'),
  grid('Grid');

  final String label;

  const ScreenViewMode(this.label);

  static ScreenViewMode fromName(String? name) {
    return ScreenViewMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => ScreenViewMode.grid,
    );
  }
}

enum CategoryIconShape {
  circle('Circle'),
  square('Square'),
  roundedSquare('Rounded square'),
  squircle('Squircle'),
  hexagon('Hexagon'),
  diamond('Diamond');

  final String label;

  const CategoryIconShape(this.label);

  static CategoryIconShape fromName(String? name) =>
      CategoryIconShape.values.firstWhere(
        (shape) => shape.name == name,
        orElse: () => CategoryIconShape.roundedSquare,
      );
}

/// Persisted visibility, color style, and typography settings for Fynza.
class AppearancePreferences {
  static const int dashboardOptionCount = 10;
  static const int navigationShortcutOptionCount = 4;
  static const int statsOptionCount = 11;
  static const int responsiveGridColumns = 0;
  static const List<int> gridColumnOptions = [responsiveGridColumns, 2, 3, 4];
  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.30;
  static const double minLetterSpacingOffset = -0.5;
  static const double maxLetterSpacingOffset = 1.0;
  static const double minLineHeightScale = 0.85;
  static const double maxLineHeightScale = 1.40;

  // Color style & typography
  final AppThemeStyle themeStyle;
  final bool amoledDark;
  final AppFontOption fontOption;
  final double fontScale;
  final AppFontWeightOption fontWeight;
  final double letterSpacingOffset;
  final double lineHeightScale;
  final String? deviceFontPath;
  final String? deviceFontName;
  final String? deviceFontFamily;
  final String? customFontPath;
  final String? customFontName;
  final String? customFontFamily;

  // Dashboard sections
  final bool showDashboardHeader;
  final bool showDashboardNetBalance;
  final bool showDashboardExpense;
  final bool showDashboardIncome;
  final bool showDashboardSpendingChart;
  final DashboardChartOption dashboardChartOption;
  final bool showDashboardBudgets;
  final bool showDashboardCategories;
  final bool showDashboardRecentTransactions;
  final bool showDashboardTransactionsShortcut;
  final bool showDashboardStatsShortcut;

  // Optional app navigation destinations
  final bool showBudgetNavigationShortcut;
  final bool showCategoryNavigationShortcut;
  final bool showTransactionsNavigationShortcut;
  final bool showStatsNavigationShortcut;

  // Stats metric cards
  final bool showStatsIncome;
  final bool showStatsExpense;
  final bool showStatsNet;
  final bool showStatsTransactionCount;

  // Stats charts & graphs
  final bool showStatsHeatmap;
  final bool showStatsCashFlowChart;
  final bool showStatsTrendChart;
  final bool showStatsCategoryChart;
  final bool showStatsRadarChart;
  final bool showStatsScatterChart;
  final bool showStatsBudgetChart;

  // Budget and category screen layouts
  final ScreenViewMode budgetViewMode;
  final int budgetGridColumns;
  final ScreenViewMode categoryViewMode;
  final int categoryGridColumns;
  final CategoryIconShape categoryIconShape;

  static int _normalizeGridColumns(int columns) {
    if (columns == responsiveGridColumns) return responsiveGridColumns;
    return columns.clamp(2, gridColumnOptions.last).toInt();
  }

  const AppearancePreferences({
    this.themeStyle = AppThemeStyle.amber,
    this.amoledDark = false,
    this.fontOption = AppFontOption.googleSans,
    this.fontScale = 1.0,
    this.fontWeight = AppFontWeightOption.regular,
    this.letterSpacingOffset = 0.0,
    this.lineHeightScale = 1.0,
    this.deviceFontPath,
    this.deviceFontName,
    this.deviceFontFamily,
    this.customFontPath,
    this.customFontName,
    this.customFontFamily,
    this.showDashboardHeader = true,
    this.showDashboardNetBalance = true,
    this.showDashboardExpense = true,
    this.showDashboardIncome = true,
    this.showDashboardSpendingChart = true,
    this.dashboardChartOption = DashboardChartOption.spendingOverview,
    this.showDashboardBudgets = true,
    this.showDashboardCategories = true,
    this.showDashboardRecentTransactions = true,
    this.showDashboardTransactionsShortcut = false,
    this.showDashboardStatsShortcut = false,
    this.showBudgetNavigationShortcut = false,
    this.showCategoryNavigationShortcut = false,
    this.showTransactionsNavigationShortcut = true,
    this.showStatsNavigationShortcut = true,
    this.showStatsIncome = true,
    this.showStatsExpense = true,
    this.showStatsNet = true,
    this.showStatsTransactionCount = true,
    this.showStatsHeatmap = true,
    this.showStatsCashFlowChart = true,
    this.showStatsTrendChart = true,
    this.showStatsCategoryChart = true,
    this.showStatsRadarChart = true,
    this.showStatsScatterChart = true,
    this.showStatsBudgetChart = true,
    this.budgetViewMode = ScreenViewMode.grid,
    this.budgetGridColumns = responsiveGridColumns,
    this.categoryViewMode = ScreenViewMode.grid,
    this.categoryGridColumns = responsiveGridColumns,
    this.categoryIconShape = CategoryIconShape.roundedSquare,
  });

  bool get hasDeviceFont =>
      deviceFontPath != null &&
      deviceFontPath!.isNotEmpty &&
      deviceFontFamily != null &&
      deviceFontFamily!.isNotEmpty;

  bool get hasCustomFont =>
      customFontPath != null &&
      customFontPath!.isNotEmpty &&
      customFontFamily != null &&
      customFontFamily!.isNotEmpty;

  String get activeFontDisplayName {
    if (fontOption == AppFontOption.device && hasDeviceFont) {
      return deviceFontName ?? AppFontOption.device.label;
    }
    if (fontOption == AppFontOption.device && !hasDeviceFont) {
      return AppFontOption.googleSans.label;
    }
    if (fontOption == AppFontOption.custom && hasCustomFont) {
      return customFontName ?? 'Custom Font';
    }
    if (fontOption == AppFontOption.custom && !hasCustomFont) {
      return AppFontOption.googleSans.label;
    }
    return fontOption.label;
  }

  String? get effectiveFontFamily {
    return switch (fontOption) {
      AppFontOption.device =>
        hasDeviceFont ? deviceFontFamily : AppFontOption.googleSans.fontFamily,
      AppFontOption.custom =>
        hasCustomFont ? customFontFamily : AppFontOption.googleSans.fontFamily,
      _ => fontOption.fontFamily,
    };
  }

  bool get hasDefaultTypography =>
      fontOption == AppFontOption.googleSans &&
      (fontScale - 1.0).abs() < 0.001 &&
      fontWeight == AppFontWeightOption.regular &&
      letterSpacingOffset.abs() < 0.001 &&
      (lineHeightScale - 1.0).abs() < 0.001;

  int get dashboardVisibleCount => [
    showDashboardHeader,
    showDashboardNetBalance,
    showDashboardExpense,
    showDashboardIncome,
    showDashboardSpendingChart,
    showDashboardBudgets,
    showDashboardCategories,
    showDashboardRecentTransactions,
    showDashboardTransactionsShortcut,
    showDashboardStatsShortcut,
  ].where((v) => v).length;

  int get statsVisibleCount => [
    showStatsIncome,
    showStatsExpense,
    showStatsNet,
    showStatsTransactionCount,
    showStatsHeatmap,
    showStatsCashFlowChart,
    showStatsTrendChart,
    showStatsCategoryChart,
    showStatsRadarChart,
    showStatsScatterChart,
    showStatsBudgetChart,
  ].where((v) => v).length;

  int get navigationShortcutCount => [
    showBudgetNavigationShortcut,
    showCategoryNavigationShortcut,
    showTransactionsNavigationShortcut,
    showStatsNavigationShortcut,
  ].where((v) => v).length;

  bool get hasAnyDashboardSection => dashboardVisibleCount > 0;

  bool get hasAnyDashboardSummaryCard =>
      showDashboardNetBalance || showDashboardExpense || showDashboardIncome;

  bool get hasAnyDashboardQuickAccess =>
      showDashboardBudgets ||
      showDashboardCategories ||
      showDashboardTransactionsShortcut ||
      showDashboardStatsShortcut;

  bool get hasAnyStatsMetric =>
      showStatsIncome ||
      showStatsExpense ||
      showStatsNet ||
      showStatsTransactionCount;

  bool get hasAnyStatsSection => statsVisibleCount > 0;

  AppearancePreferences copyWith({
    AppThemeStyle? themeStyle,
    bool? amoledDark,
    AppFontOption? fontOption,
    double? fontScale,
    AppFontWeightOption? fontWeight,
    double? letterSpacingOffset,
    double? lineHeightScale,
    String? deviceFontPath,
    String? deviceFontName,
    String? deviceFontFamily,
    bool clearDeviceFont = false,
    String? customFontPath,
    String? customFontName,
    String? customFontFamily,
    bool clearCustomFont = false,
    bool? showDashboardHeader,
    bool? showDashboardNetBalance,
    bool? showDashboardExpense,
    bool? showDashboardIncome,
    bool? showDashboardSpendingChart,
    DashboardChartOption? dashboardChartOption,
    bool? showDashboardBudgets,
    bool? showDashboardCategories,
    bool? showDashboardRecentTransactions,
    bool? showDashboardTransactionsShortcut,
    bool? showDashboardStatsShortcut,
    bool? showBudgetNavigationShortcut,
    bool? showCategoryNavigationShortcut,
    bool? showTransactionsNavigationShortcut,
    bool? showStatsNavigationShortcut,
    bool? showStatsIncome,
    bool? showStatsExpense,
    bool? showStatsNet,
    bool? showStatsTransactionCount,
    bool? showStatsHeatmap,
    bool? showStatsCashFlowChart,
    bool? showStatsTrendChart,
    bool? showStatsCategoryChart,
    bool? showStatsRadarChart,
    bool? showStatsScatterChart,
    bool? showStatsBudgetChart,
    ScreenViewMode? budgetViewMode,
    int? budgetGridColumns,
    ScreenViewMode? categoryViewMode,
    int? categoryGridColumns,
    CategoryIconShape? categoryIconShape,
  }) {
    return AppearancePreferences(
      themeStyle: themeStyle ?? this.themeStyle,
      amoledDark: amoledDark ?? this.amoledDark,
      fontOption: fontOption ?? this.fontOption,
      fontScale: (fontScale ?? this.fontScale)
          .clamp(minFontScale, maxFontScale)
          .toDouble(),
      fontWeight: fontWeight ?? this.fontWeight,
      letterSpacingOffset: (letterSpacingOffset ?? this.letterSpacingOffset)
          .clamp(minLetterSpacingOffset, maxLetterSpacingOffset)
          .toDouble(),
      lineHeightScale: (lineHeightScale ?? this.lineHeightScale)
          .clamp(minLineHeightScale, maxLineHeightScale)
          .toDouble(),
      deviceFontPath: clearDeviceFont
          ? null
          : (deviceFontPath ?? this.deviceFontPath),
      deviceFontName: clearDeviceFont
          ? null
          : (deviceFontName ?? this.deviceFontName),
      deviceFontFamily: clearDeviceFont
          ? null
          : (deviceFontFamily ?? this.deviceFontFamily),
      customFontPath: clearCustomFont
          ? null
          : (customFontPath ?? this.customFontPath),
      customFontName: clearCustomFont
          ? null
          : (customFontName ?? this.customFontName),
      customFontFamily: clearCustomFont
          ? null
          : (customFontFamily ?? this.customFontFamily),
      showDashboardHeader: showDashboardHeader ?? this.showDashboardHeader,
      showDashboardNetBalance:
          showDashboardNetBalance ?? this.showDashboardNetBalance,
      showDashboardExpense: showDashboardExpense ?? this.showDashboardExpense,
      showDashboardIncome: showDashboardIncome ?? this.showDashboardIncome,
      showDashboardSpendingChart:
          showDashboardSpendingChart ?? this.showDashboardSpendingChart,
      dashboardChartOption: dashboardChartOption ?? this.dashboardChartOption,
      showDashboardBudgets: showDashboardBudgets ?? this.showDashboardBudgets,
      showDashboardCategories:
          showDashboardCategories ?? this.showDashboardCategories,
      showDashboardRecentTransactions:
          showDashboardRecentTransactions ??
          this.showDashboardRecentTransactions,
      showDashboardTransactionsShortcut:
          showDashboardTransactionsShortcut ??
          this.showDashboardTransactionsShortcut,
      showDashboardStatsShortcut:
          showDashboardStatsShortcut ?? this.showDashboardStatsShortcut,
      showBudgetNavigationShortcut:
          showBudgetNavigationShortcut ?? this.showBudgetNavigationShortcut,
      showCategoryNavigationShortcut:
          showCategoryNavigationShortcut ?? this.showCategoryNavigationShortcut,
      showTransactionsNavigationShortcut:
          showTransactionsNavigationShortcut ??
          this.showTransactionsNavigationShortcut,
      showStatsNavigationShortcut:
          showStatsNavigationShortcut ?? this.showStatsNavigationShortcut,
      showStatsIncome: showStatsIncome ?? this.showStatsIncome,
      showStatsExpense: showStatsExpense ?? this.showStatsExpense,
      showStatsNet: showStatsNet ?? this.showStatsNet,
      showStatsTransactionCount:
          showStatsTransactionCount ?? this.showStatsTransactionCount,
      showStatsHeatmap: showStatsHeatmap ?? this.showStatsHeatmap,
      showStatsCashFlowChart:
          showStatsCashFlowChart ?? this.showStatsCashFlowChart,
      showStatsTrendChart: showStatsTrendChart ?? this.showStatsTrendChart,
      showStatsCategoryChart:
          showStatsCategoryChart ?? this.showStatsCategoryChart,
      showStatsRadarChart: showStatsRadarChart ?? this.showStatsRadarChart,
      showStatsScatterChart:
          showStatsScatterChart ?? this.showStatsScatterChart,
      showStatsBudgetChart: showStatsBudgetChart ?? this.showStatsBudgetChart,
      budgetViewMode: budgetViewMode ?? this.budgetViewMode,
      budgetGridColumns: _normalizeGridColumns(
        budgetGridColumns ?? this.budgetGridColumns,
      ),
      categoryViewMode: categoryViewMode ?? this.categoryViewMode,
      categoryGridColumns: _normalizeGridColumns(
        categoryGridColumns ?? this.categoryGridColumns,
      ),
      categoryIconShape: categoryIconShape ?? this.categoryIconShape,
    );
  }

  Map<String, dynamic> toJson() => {
    'themeStyle': themeStyle.name,
    'amoledDark': amoledDark,
    'fontOption': fontOption.name,
    'fontScale': fontScale,
    'fontWeight': fontWeight.name,
    'letterSpacingOffset': letterSpacingOffset,
    'lineHeightScale': lineHeightScale,
    'deviceFontPath': deviceFontPath,
    'deviceFontName': deviceFontName,
    'deviceFontFamily': deviceFontFamily,
    'customFontPath': customFontPath,
    'customFontName': customFontName,
    'customFontFamily': customFontFamily,
    'showDashboardHeader': showDashboardHeader,
    'showDashboardNetBalance': showDashboardNetBalance,
    'showDashboardExpense': showDashboardExpense,
    'showDashboardIncome': showDashboardIncome,
    'showDashboardSpendingChart': showDashboardSpendingChart,
    'dashboardChartOption': dashboardChartOption.name,
    'showDashboardBudgets': showDashboardBudgets,
    'showDashboardCategories': showDashboardCategories,
    'showDashboardRecentTransactions': showDashboardRecentTransactions,
    'showDashboardTransactionsShortcut': showDashboardTransactionsShortcut,
    'showDashboardStatsShortcut': showDashboardStatsShortcut,
    'showBudgetNavigationShortcut': showBudgetNavigationShortcut,
    'showCategoryNavigationShortcut': showCategoryNavigationShortcut,
    'showTransactionsNavigationShortcut': showTransactionsNavigationShortcut,
    'showStatsNavigationShortcut': showStatsNavigationShortcut,
    'showStatsIncome': showStatsIncome,
    'showStatsExpense': showStatsExpense,
    'showStatsNet': showStatsNet,
    'showStatsTransactionCount': showStatsTransactionCount,
    'showStatsHeatmap': showStatsHeatmap,
    'showStatsCashFlowChart': showStatsCashFlowChart,
    'showStatsTrendChart': showStatsTrendChart,
    'showStatsCategoryChart': showStatsCategoryChart,
    'showStatsRadarChart': showStatsRadarChart,
    'showStatsScatterChart': showStatsScatterChart,
    'showStatsBudgetChart': showStatsBudgetChart,
    'budgetViewMode': budgetViewMode.name,
    'budgetGridColumns': budgetGridColumns,
    'categoryViewMode': categoryViewMode.name,
    'categoryGridColumns': categoryGridColumns,
    'categoryIconShape': categoryIconShape.name,
  };

  String encode() => jsonEncode(toJson());

  factory AppearancePreferences.fromJson(Map<String, dynamic> json) {
    bool readBool(String key) => json[key] as bool? ?? true;
    double readDouble(String key, double fallback, double min, double max) {
      final value = json[key];
      if (value is num) {
        return value.toDouble().clamp(min, max).toDouble();
      }
      return fallback;
    }

    int readGridColumns(String key, int fallback) {
      final value = json[key];
      if (value is num) {
        return _normalizeGridColumns(value.toInt());
      }
      return fallback;
    }

    return AppearancePreferences(
      themeStyle: AppThemeStyle.fromName(json['themeStyle'] as String?),
      amoledDark: json['amoledDark'] as bool? ?? false,
      fontOption: AppFontOption.fromName(json['fontOption'] as String?),
      fontScale: readDouble('fontScale', 1.0, minFontScale, maxFontScale),
      fontWeight: AppFontWeightOption.fromName(json['fontWeight'] as String?),
      letterSpacingOffset: readDouble(
        'letterSpacingOffset',
        0.0,
        minLetterSpacingOffset,
        maxLetterSpacingOffset,
      ),
      lineHeightScale: readDouble(
        'lineHeightScale',
        1.0,
        minLineHeightScale,
        maxLineHeightScale,
      ),
      deviceFontPath: json['deviceFontPath'] as String?,
      deviceFontName: json['deviceFontName'] as String?,
      deviceFontFamily: json['deviceFontFamily'] as String?,
      customFontPath: json['customFontPath'] as String?,
      customFontName: json['customFontName'] as String?,
      customFontFamily: json['customFontFamily'] as String?,
      showDashboardHeader: readBool('showDashboardHeader'),
      showDashboardNetBalance: readBool('showDashboardNetBalance'),
      showDashboardExpense: readBool('showDashboardExpense'),
      showDashboardIncome: readBool('showDashboardIncome'),
      showDashboardSpendingChart: readBool('showDashboardSpendingChart'),
      dashboardChartOption: DashboardChartOption.fromName(
        json['dashboardChartOption'] as String?,
      ),
      showDashboardBudgets: readBool('showDashboardBudgets'),
      showDashboardCategories: readBool('showDashboardCategories'),
      showDashboardRecentTransactions: readBool(
        'showDashboardRecentTransactions',
      ),
      showDashboardTransactionsShortcut:
          json['showDashboardTransactionsShortcut'] as bool? ?? false,
      showDashboardStatsShortcut:
          json['showDashboardStatsShortcut'] as bool? ?? false,
      showBudgetNavigationShortcut:
          json['showBudgetNavigationShortcut'] as bool? ?? false,
      showCategoryNavigationShortcut:
          json['showCategoryNavigationShortcut'] as bool? ?? false,
      showTransactionsNavigationShortcut: readBool(
        'showTransactionsNavigationShortcut',
      ),
      showStatsNavigationShortcut: readBool('showStatsNavigationShortcut'),
      showStatsIncome: readBool('showStatsIncome'),
      showStatsExpense: readBool('showStatsExpense'),
      showStatsNet: readBool('showStatsNet'),
      showStatsTransactionCount: readBool('showStatsTransactionCount'),
      showStatsHeatmap: readBool('showStatsHeatmap'),
      showStatsCashFlowChart: readBool('showStatsCashFlowChart'),
      showStatsTrendChart: readBool('showStatsTrendChart'),
      showStatsCategoryChart: readBool('showStatsCategoryChart'),
      showStatsRadarChart: readBool('showStatsRadarChart'),
      showStatsScatterChart: readBool('showStatsScatterChart'),
      showStatsBudgetChart: readBool('showStatsBudgetChart'),
      budgetViewMode: ScreenViewMode.fromName(
        json['budgetViewMode'] as String?,
      ),
      budgetGridColumns: readGridColumns(
        'budgetGridColumns',
        responsiveGridColumns,
      ),
      categoryViewMode: ScreenViewMode.fromName(
        json['categoryViewMode'] as String?,
      ),
      categoryGridColumns: readGridColumns(
        'categoryGridColumns',
        responsiveGridColumns,
      ),
      categoryIconShape: CategoryIconShape.fromName(
        json['categoryIconShape'] as String?,
      ),
    );
  }

  static AppearancePreferences decode(String? raw) {
    if (raw == null || raw.isEmpty) return const AppearancePreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppearancePreferences.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppearancePreferences.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {}
    return const AppearancePreferences();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppearancePreferences &&
          themeStyle == other.themeStyle &&
          amoledDark == other.amoledDark &&
          fontOption == other.fontOption &&
          fontScale == other.fontScale &&
          fontWeight == other.fontWeight &&
          letterSpacingOffset == other.letterSpacingOffset &&
          lineHeightScale == other.lineHeightScale &&
          deviceFontPath == other.deviceFontPath &&
          deviceFontName == other.deviceFontName &&
          deviceFontFamily == other.deviceFontFamily &&
          customFontPath == other.customFontPath &&
          customFontName == other.customFontName &&
          customFontFamily == other.customFontFamily &&
          showDashboardHeader == other.showDashboardHeader &&
          showDashboardNetBalance == other.showDashboardNetBalance &&
          showDashboardExpense == other.showDashboardExpense &&
          showDashboardIncome == other.showDashboardIncome &&
          showDashboardSpendingChart == other.showDashboardSpendingChart &&
          dashboardChartOption == other.dashboardChartOption &&
          showDashboardBudgets == other.showDashboardBudgets &&
          showDashboardCategories == other.showDashboardCategories &&
          showDashboardRecentTransactions ==
              other.showDashboardRecentTransactions &&
          showDashboardTransactionsShortcut ==
              other.showDashboardTransactionsShortcut &&
          showDashboardStatsShortcut == other.showDashboardStatsShortcut &&
          showBudgetNavigationShortcut == other.showBudgetNavigationShortcut &&
          showCategoryNavigationShortcut ==
              other.showCategoryNavigationShortcut &&
          showTransactionsNavigationShortcut ==
              other.showTransactionsNavigationShortcut &&
          showStatsNavigationShortcut == other.showStatsNavigationShortcut &&
          showStatsIncome == other.showStatsIncome &&
          showStatsExpense == other.showStatsExpense &&
          showStatsNet == other.showStatsNet &&
          showStatsTransactionCount == other.showStatsTransactionCount &&
          showStatsHeatmap == other.showStatsHeatmap &&
          showStatsCashFlowChart == other.showStatsCashFlowChart &&
          showStatsTrendChart == other.showStatsTrendChart &&
          showStatsCategoryChart == other.showStatsCategoryChart &&
          showStatsRadarChart == other.showStatsRadarChart &&
          showStatsScatterChart == other.showStatsScatterChart &&
          showStatsBudgetChart == other.showStatsBudgetChart &&
          budgetViewMode == other.budgetViewMode &&
          budgetGridColumns == other.budgetGridColumns &&
          categoryViewMode == other.categoryViewMode &&
          categoryGridColumns == other.categoryGridColumns &&
          categoryIconShape == other.categoryIconShape;

  @override
  int get hashCode => Object.hashAll([
    themeStyle,
    amoledDark,
    fontOption,
    fontScale,
    fontWeight,
    letterSpacingOffset,
    lineHeightScale,
    deviceFontPath,
    deviceFontName,
    deviceFontFamily,
    customFontPath,
    customFontName,
    customFontFamily,
    showDashboardHeader,
    showDashboardNetBalance,
    showDashboardExpense,
    showDashboardIncome,
    showDashboardSpendingChart,
    dashboardChartOption,
    showDashboardBudgets,
    showDashboardCategories,
    showDashboardRecentTransactions,
    showDashboardTransactionsShortcut,
    showDashboardStatsShortcut,
    showBudgetNavigationShortcut,
    showCategoryNavigationShortcut,
    showTransactionsNavigationShortcut,
    showStatsNavigationShortcut,
    showStatsIncome,
    showStatsExpense,
    showStatsNet,
    showStatsTransactionCount,
    showStatsHeatmap,
    showStatsCashFlowChart,
    showStatsTrendChart,
    showStatsCategoryChart,
    showStatsRadarChart,
    showStatsScatterChart,
    showStatsBudgetChart,
    budgetViewMode,
    budgetGridColumns,
    categoryViewMode,
    categoryGridColumns,
    categoryIconShape,
  ]);
}
