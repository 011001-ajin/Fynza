import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';
import 'package:fynza/shared/widgets/fluid_segmented_control.dart';
import '../../../../core/constants/capture_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/app_font_settings.dart';
import '../../../../shared/models/app_theme_mode.dart';
import '../../../../shared/models/app_theme_style.dart';
import '../../../../shared/models/dashboard_chart_option.dart';
import '../../../../shared/models/appearance_preferences.dart';
import '../../../../shared/providers/app_alert_provider.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../shared/models/app_currency.dart';
import '../../../../shared/navigation/app_route_names.dart';
import '../../../../shared/providers/auto_capture_enabled_provider.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../core/di/database_provider.dart'
    show transactionImportRepositoryProvider;
import '../../../../features/transaction_import/domain/models/transaction_import.dart';
import '../../../../features/transaction_import/presentation/widgets/transaction_import_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isCurrencyExpanded = false;
  bool _isStyleExpanded = false;
  bool _isFontExpanded = false;
  bool _isCategoryIconShapeExpanded = false;
  bool _isAdvancedFontExpanded = false;
  bool _isDashboardExpanded = false;
  bool _isNavigationExpanded = false;
  bool _isScreenLayoutsExpanded = false;
  bool _isStatsExpanded = false;
  bool _isPickingFont = false;

  Future<void> _openTransactionImportDialog() async {
    final result = await showDialog<TransactionImportResult>(
      context: context,
      builder: (_) => TransactionImportDialog(
        repository: ref.read(transactionImportRepositoryProvider),
      ),
    );
    if (result == null || !mounted) return;

    final message = result.skippedDuplicateCount == 0
        ? 'Imported ${result.importedCount} transactions.'
        : 'Imported ${result.importedCount} transactions; skipped ${result.skippedDuplicateCount} possible duplicates.';
    ref
        .read(appAlertProvider.notifier)
        .show(message, tone: AppAlertTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedCurrency = ref.watch(selectedCurrencyProvider);
    final customDetails = ref.watch(customCurrencyProvider);
    final currencyNotifier = ref.read(selectedCurrencyProvider.notifier);
    final customNotifier = ref.read(customCurrencyProvider.notifier);
    final selectedThemeMode = ref.watch(themeModeProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);
    final appearance = ref.watch(appearancePreferencesProvider);
    final appearanceNotifier = ref.read(appearancePreferencesProvider.notifier);
    final deviceFontsAsync = _isFontExpanded
        ? ref.watch(deviceFontsProvider)
        : null;
    final isDeviceFontsLoading = deviceFontsAsync?.isLoading ?? false;
    final deviceFonts =
        deviceFontsAsync?.valueOrNull ?? const <DeviceFontInfo>[];
    final dynamicPalette = ref.watch(dynamicColorPaletteProvider);
    final dynamicPaletteNotifier = ref.read(
      dynamicColorPaletteProvider.notifier,
    );

    void updateDestinationAccess({
      required bool value,
      required bool fromDashboard,
      required AppearancePreferences Function(AppearancePreferences, bool, bool)
      update,
    }) {
      appearanceNotifier.update((state) {
        // Keep exactly one placement enabled. Turning the active placement off
        // automatically moves this destination to its counterpart.
        final showOnDashboard = fromDashboard ? value : !value;
        final showInNavigation = !showOnDashboard;
        return update(state, showOnDashboard, showInNavigation);
      });
    }

    // Effective display values — use custom details when 'Other' is active
    final badgeSymbol =
        selectedCurrency == AppCurrency.custom && customDetails != null
        ? customDetails.symbol
        : selectedCurrency.symbol;
    final badgeCode =
        selectedCurrency == AppCurrency.custom && customDetails != null
        ? customDetails.code
        : selectedCurrency.code;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: FadingScrollBoundary(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            const SizedBox(height: 8),
            const _SectionHeader(label: 'Currency Setting'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _isCurrencyExpanded = !_isCurrencyExpanded;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header row with icon, label, and current badge
                      Row(
                        children: [
                          Icon(
                            Icons.currency_exchange_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Currency',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$badgeSymbol  $badgeCode',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _isCurrencyExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),

                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: _isCurrencyExpanded
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 12),
                                  Text(
                                    'Choose the currency used throughout the app',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  // Grid of currency chips
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: AppCurrency.values.map((
                                      currency,
                                    ) {
                                      final isSelected =
                                          currency == selectedCurrency;
                                      final isCustom =
                                          currency == AppCurrency.custom;

                                      String displaySymbol = currency.symbol;
                                      String displayCode = currency.code;
                                      IconData? overrideIcon;

                                      if (isCustom) {
                                        if (customDetails != null) {
                                          displaySymbol = customDetails.symbol;
                                          displayCode = customDetails.code;
                                        } else {
                                          displaySymbol = '?';
                                          displayCode = 'OTHER';
                                          overrideIcon = Icons.edit_rounded;
                                        }
                                      }

                                      return _CurrencyChip(
                                        symbol: displaySymbol,
                                        code: displayCode,
                                        icon: overrideIcon,
                                        isSelected: isSelected,
                                        onTap: () {
                                          if (isCustom) {
                                            _showCustomCurrencyDialog(
                                              context,
                                              currentDetails: customDetails,
                                              onSave: (details) async {
                                                await customNotifier.setDetails(
                                                  details,
                                                );
                                                await currencyNotifier
                                                    .setCurrency(
                                                      AppCurrency.custom,
                                                    );
                                                setState(() {
                                                  _isCurrencyExpanded = false;
                                                });
                                              },
                                              onDelete: () async {
                                                await customNotifier
                                                    .clearDetails();
                                                await currencyNotifier
                                                    .setCurrency(
                                                      AppCurrency.usd,
                                                    );
                                                setState(() {
                                                  _isCurrencyExpanded = false;
                                                });
                                              },
                                            );
                                          } else {
                                            currencyNotifier.setCurrency(
                                              currency,
                                            );
                                            setState(() {
                                              _isCurrencyExpanded = false;
                                            });
                                          }
                                        },
                                      );
                                    }).toList(),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _SectionHeader(label: 'Appearance'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Theme',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                selectedThemeMode.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FluidSegmentedControl<AppThemeMode>(
                        padding: EdgeInsets.zero,
                        items: AppThemeMode.values,
                        selectedItem: selectedThemeMode,
                        onSelectedItemChanged: themeNotifier.setThemeMode,
                        labelBuilder: (mode) => mode.label,
                        iconBuilder: (mode) => switch (mode) {
                          AppThemeMode.system => Icons.brightness_auto_outlined,
                          AppThemeMode.light => Icons.light_mode_outlined,
                          AppThemeMode.dark => Icons.dark_mode_outlined,
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _ThemeStyleCard(
              selectedStyle: appearance.themeStyle,
              dynamicPalette: dynamicPalette,
              amoledDark: appearance.amoledDark,
              isExpanded: _isStyleExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isStyleExpanded = !_isStyleExpanded;
                });
              },
              onSelectStyle: (style) async {
                if (style == AppThemeStyle.dynamic) {
                  await dynamicPaletteNotifier.refresh();
                }
                await appearanceNotifier.update(
                  (c) => c.copyWith(themeStyle: style),
                );
              },
              onAmoledDarkChanged: (enabled) {
                appearanceNotifier.update(
                  (current) => current.copyWith(amoledDark: enabled),
                );
              },
            ),
            _FontCustomizationCard(
              appearance: appearance,
              deviceFonts: deviceFonts,
              isDeviceFontsLoading: isDeviceFontsLoading,
              isExpanded: _isFontExpanded,
              isAdvancedExpanded: _isAdvancedFontExpanded,
              isPickingFont: _isPickingFont,
              onToggleExpanded: () {
                setState(() {
                  _isFontExpanded = !_isFontExpanded;
                });
              },
              onToggleAdvanced: () {
                setState(() {
                  _isAdvancedFontExpanded = !_isAdvancedFontExpanded;
                });
              },
              onSelectFontOption: (option) {
                appearanceNotifier.update(
                  (c) => c.copyWith(fontOption: option),
                );
              },
              onSelectDeviceFont: (font) async {
                await appearanceNotifier.selectDeviceFont(font);
              },
              onPickCustomFont: () async {
                setState(() => _isPickingFont = true);
                try {
                  final info = await appearanceNotifier
                      .pickAndApplyCustomFont();
                  if (!context.mounted || info == null) return;
                  ref
                      .read(appAlertProvider.notifier)
                      .show(
                        'Loaded custom font "${info.displayName}"',
                        tone: AppAlertTone.success,
                      );
                } catch (e) {
                  if (!context.mounted) return;
                  ref
                      .read(appAlertProvider.notifier)
                      .show(
                        'Could not load font: $e',
                        tone: AppAlertTone.error,
                      );
                } finally {
                  if (mounted) {
                    setState(() => _isPickingFont = false);
                  }
                }
              },
              onRemoveCustomFont: () async {
                await appearanceNotifier.removeCustomFont();
                if (!context.mounted) return;
                ref
                    .read(appAlertProvider.notifier)
                    .show(
                      'Custom font removed',
                      tone: AppAlertTone.information,
                    );
              },
              onWeightChanged: (weight) {
                appearanceNotifier.update(
                  (c) => c.copyWith(fontWeight: weight),
                );
              },
              onFontScaleChanged: (scale) {
                appearanceNotifier.update((c) => c.copyWith(fontScale: scale));
              },
              onLineHeightChanged: (height) {
                appearanceNotifier.update(
                  (c) => c.copyWith(lineHeightScale: height),
                );
              },
              onLetterSpacingChanged: (spacing) {
                appearanceNotifier.update(
                  (c) => c.copyWith(letterSpacingOffset: spacing),
                );
              },
              onResetFont: () => appearanceNotifier.resetTypography(),
            ),
            _CategoryIconShapeCard(
              selectedShape: appearance.categoryIconShape,
              isExpanded: _isCategoryIconShapeExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isCategoryIconShapeExpanded = !_isCategoryIconShapeExpanded;
                });
              },
              onSelected: (shape) => appearanceNotifier.update(
                (current) => current.copyWith(categoryIconShape: shape),
              ),
            ),
            _ExpandableVisibilityCard(
              icon: Icons.dashboard_customize_outlined,
              title: 'Dashboard layout',
              subtitle: 'Choose cards and sections shown on Dashboard',
              badgeLabel:
                  '${appearance.dashboardVisibleCount}/${AppearancePreferences.dashboardOptionCount}',
              isExpanded: _isDashboardExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isDashboardExpanded = !_isDashboardExpanded;
                });
              },
              showResetAction:
                  appearance.dashboardVisibleCount <
                  AppearancePreferences.dashboardOptionCount,
              onShowAll: () => appearanceNotifier.update(
                (current) => current.copyWith(
                  showDashboardHeader: true,
                  showDashboardNetBalance: true,
                  showDashboardExpense: true,
                  showDashboardIncome: true,
                  showDashboardSpendingChart: true,
                  showDashboardBudgets: true,
                  showDashboardCategories: true,
                  showDashboardRecentTransactions: true,
                  showDashboardTransactionsShortcut: true,
                  showDashboardStatsShortcut: true,
                  showBudgetNavigationShortcut: false,
                  showCategoryNavigationShortcut: false,
                  showTransactionsNavigationShortcut: false,
                  showStatsNavigationShortcut: false,
                ),
              ),
              groups: [
                _VisibilityGroup(
                  options: [
                    _VisibilityOption(
                      title: 'Overview header',
                      subtitle: 'Greeting and title at top of Dashboard',
                      icon: Icons.title_rounded,
                      value: appearance.showDashboardHeader,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardHeader: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Net balance card',
                      subtitle: 'Total balance summary for the month',
                      icon: Icons.account_balance_wallet_outlined,
                      value: appearance.showDashboardNetBalance,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardNetBalance: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Expense card',
                      subtitle: 'Monthly spending total card',
                      icon: Icons.arrow_upward_rounded,
                      value: appearance.showDashboardExpense,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardExpense: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Income card',
                      subtitle: 'Monthly income total card',
                      icon: Icons.arrow_downward_rounded,
                      value: appearance.showDashboardIncome,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardIncome: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Dashboard chart',
                      subtitle: 'Show the selected chart on Dashboard',
                      icon: Icons.donut_large_outlined,
                      value: appearance.showDashboardSpendingChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardSpendingChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Budgets shortcut',
                      subtitle: 'Show on Dashboard; removes its navigation tab',
                      icon: Icons.pie_chart_outline,
                      value: appearance.showDashboardBudgets,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: true,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardBudgets: dashboard,
                              showBudgetNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Categories shortcut',
                      subtitle: 'Show on Dashboard; removes its navigation tab',
                      icon: Icons.category_outlined,
                      value: appearance.showDashboardCategories,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: true,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardCategories: dashboard,
                              showCategoryNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Recent transactions',
                      subtitle: 'Latest transactions list on Dashboard',
                      icon: Icons.receipt_long_outlined,
                      value: appearance.showDashboardRecentTransactions,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showDashboardRecentTransactions: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Transactions shortcut',
                      subtitle: 'Show on Dashboard; removes its navigation tab',
                      icon: Icons.receipt_long_outlined,
                      value: appearance.showDashboardTransactionsShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: true,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardTransactionsShortcut: dashboard,
                              showTransactionsNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Stats shortcut',
                      subtitle: 'Show on Dashboard; removes its navigation tab',
                      icon: Icons.insights_outlined,
                      value: appearance.showDashboardStatsShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: true,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardStatsShortcut: dashboard,
                              showStatsNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
              footer: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _DashboardChartPicker(
                  selectedOption: appearance.dashboardChartOption,
                  onSelected: (option) => appearanceNotifier.update(
                    (current) => current.copyWith(dashboardChartOption: option),
                  ),
                ),
              ),
            ),
            _ExpandableVisibilityCard(
              icon: Icons.navigation_outlined,
              title: 'App navigation',
              subtitle:
                  'Choose which tabs appear; each destination stays accessible on Dashboard or in navigation',
              badgeLabel:
                  '${appearance.navigationShortcutCount}/${AppearancePreferences.navigationShortcutOptionCount}',
              isExpanded: _isNavigationExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isNavigationExpanded = !_isNavigationExpanded;
                });
              },
              showResetAction:
                  appearance.navigationShortcutCount <
                  AppearancePreferences.navigationShortcutOptionCount,
              onShowAll: () => appearanceNotifier.update(
                (current) => current.copyWith(
                  showBudgetNavigationShortcut: true,
                  showCategoryNavigationShortcut: true,
                  showTransactionsNavigationShortcut: true,
                  showStatsNavigationShortcut: true,
                  showDashboardBudgets: false,
                  showDashboardCategories: false,
                  showDashboardTransactionsShortcut: false,
                  showDashboardStatsShortcut: false,
                ),
              ),
              groups: [
                _VisibilityGroup(
                  options: [
                    _VisibilityOption(
                      title: 'Transactions navigation tab',
                      subtitle:
                          'Show in app navigation; removes its Dashboard shortcut',
                      icon: Icons.receipt_long_outlined,
                      value: appearance.showTransactionsNavigationShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: false,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardTransactionsShortcut: dashboard,
                              showTransactionsNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Stats navigation tab',
                      subtitle:
                          'Show in app navigation; removes its Dashboard shortcut',
                      icon: Icons.insights_outlined,
                      value: appearance.showStatsNavigationShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: false,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardStatsShortcut: dashboard,
                              showStatsNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Budget navigation tab',
                      subtitle:
                          'Show in app navigation; removes its Dashboard shortcut',
                      icon: Icons.pie_chart_outline,
                      value: appearance.showBudgetNavigationShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: false,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardBudgets: dashboard,
                              showBudgetNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Category navigation tab',
                      subtitle:
                          'Show in app navigation; removes its Dashboard shortcut',
                      icon: Icons.category_outlined,
                      value: appearance.showCategoryNavigationShortcut,
                      onChanged: (value) => updateDestinationAccess(
                        value: value,
                        fromDashboard: false,
                        update: (current, dashboard, navigation) =>
                            current.copyWith(
                              showDashboardCategories: dashboard,
                              showCategoryNavigationShortcut: navigation,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            _LayoutCustomizationCard(
              badgeLabel:
                  '${_layoutSummary(appearance.budgetViewMode, appearance.budgetGridColumns)} · ${_layoutSummary(appearance.categoryViewMode, appearance.categoryGridColumns)}',
              isExpanded: _isScreenLayoutsExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isScreenLayoutsExpanded = !_isScreenLayoutsExpanded;
                });
              },
              budgetViewMode: appearance.budgetViewMode,
              budgetGridColumns: appearance.budgetGridColumns,
              onBudgetViewModeChanged: (mode) => appearanceNotifier.update(
                (current) => current.copyWith(budgetViewMode: mode),
              ),
              onBudgetGridColumnsChanged: (columns) =>
                  appearanceNotifier.update(
                    (current) => current.copyWith(budgetGridColumns: columns),
                  ),
              categoryViewMode: appearance.categoryViewMode,
              categoryGridColumns: appearance.categoryGridColumns,
              onCategoryViewModeChanged: (mode) => appearanceNotifier.update(
                (current) => current.copyWith(categoryViewMode: mode),
              ),
              onCategoryGridColumnsChanged: (columns) =>
                  appearanceNotifier.update(
                    (current) => current.copyWith(categoryGridColumns: columns),
                  ),
            ),
            _ExpandableVisibilityCard(
              icon: Icons.insights_outlined,
              title: 'Stats & charts',
              subtitle: 'Choose metrics, charts, and graphs on Stats',
              badgeLabel:
                  '${appearance.statsVisibleCount}/${AppearancePreferences.statsOptionCount}',
              isExpanded: _isStatsExpanded,
              onToggleExpanded: () {
                setState(() {
                  _isStatsExpanded = !_isStatsExpanded;
                });
              },
              showResetAction:
                  appearance.statsVisibleCount <
                  AppearancePreferences.statsOptionCount,
              onShowAll: () => appearanceNotifier.update(
                (current) => current.copyWith(
                  showStatsIncome: true,
                  showStatsExpense: true,
                  showStatsNet: true,
                  showStatsTransactionCount: true,
                  showStatsHeatmap: true,
                  showStatsCashFlowChart: true,
                  showStatsTrendChart: true,
                  showStatsCategoryChart: true,
                  showStatsRadarChart: true,
                  showStatsScatterChart: true,
                  showStatsBudgetChart: true,
                ),
              ),
              groups: [
                _VisibilityGroup(
                  heading: 'Summary Metrics',
                  options: [
                    _VisibilityOption(
                      title: 'Income metric',
                      subtitle: 'Yearly income card',
                      icon: Icons.arrow_downward_rounded,
                      value: appearance.showStatsIncome,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsIncome: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Expenses metric',
                      subtitle: 'Yearly expenses card',
                      icon: Icons.arrow_upward_rounded,
                      value: appearance.showStatsExpense,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsExpense: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Net metric',
                      subtitle: 'Yearly net savings card',
                      icon: Icons.balance_outlined,
                      value: appearance.showStatsNet,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsNet: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Transactions count',
                      subtitle: 'Total yearly transaction count card',
                      icon: Icons.tag_rounded,
                      value: appearance.showStatsTransactionCount,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsTransactionCount: v),
                      ),
                    ),
                  ],
                ),
                _VisibilityGroup(
                  heading: 'Charts & Graphs',
                  options: [
                    _VisibilityOption(
                      title: 'Daily spending heatmap',
                      subtitle: 'Calendar grid of daily expenses',
                      icon: Icons.calendar_view_month_outlined,
                      value: appearance.showStatsHeatmap,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsHeatmap: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Monthly cash flow',
                      subtitle: 'Income vs. expense bar chart',
                      icon: Icons.bar_chart_rounded,
                      value: appearance.showStatsCashFlowChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsCashFlowChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Expense trend',
                      subtitle: 'Monthly spending line chart',
                      icon: Icons.show_chart_rounded,
                      value: appearance.showStatsTrendChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsTrendChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Category breakdown',
                      subtitle: 'Yearly category pie chart',
                      icon: Icons.pie_chart_outline,
                      value: appearance.showStatsCategoryChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsCategoryChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Spending by weekday',
                      subtitle: 'Weekday radar chart',
                      icon: Icons.radar_outlined,
                      value: appearance.showStatsRadarChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsRadarChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Daily spend scatter',
                      subtitle: 'Spend distribution scatter plot',
                      icon: Icons.scatter_plot_outlined,
                      value: appearance.showStatsScatterChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsScatterChart: v),
                      ),
                    ),
                    _VisibilityOption(
                      title: 'Budget utilization',
                      subtitle: 'Current-month budget progress chart',
                      icon: Icons.speed_outlined,
                      value: appearance.showStatsBudgetChart,
                      onChanged: (v) => appearanceNotifier.update(
                        (c) => c.copyWith(showStatsBudgetChart: v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (selectedThemeMode != AppThemeMode.system ||
                appearance != const AppearancePreferences())
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      await themeNotifier.setThemeMode(AppThemeMode.system);
                      await appearanceNotifier.resetToDefaults();
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset appearance'),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            const _SectionHeader(label: 'Data'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(
                  Icons.storage_rounded,
                  color: theme.colorScheme.primary,
                ),
                titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Data and storage'),
                subtitle: const Text('Backup, restore, and automatic backups'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(
                    context,
                  ).pushNamed<void>(AppRouteNames.dataAndStorage);
                },
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(
                  Icons.table_view_outlined,
                  color: theme.colorScheme.primary,
                ),
                titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Import transactions'),
                subtitle: const Text(
                  'Import CSV or Excel files from Google Sheets or LibreOffice',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openTransactionImportDialog,
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(
                  Icons.picture_as_pdf_outlined,
                  color: theme.colorScheme.primary,
                ),
                titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Export financial report'),
                subtitle: const Text(
                  'Share a PDF with monthly charts and transactions',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(
                    context,
                  ).pushNamed<void>(AppRouteNames.reportExport);
                },
              ),
            ),
            if (CaptureConstants.isEnabled) ...[
              const SizedBox(height: 16),
              const _SectionHeader(label: 'Automation'),
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Icon(
                    Icons.sms_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Auto-capture transactions'),
                  subtitle: Text(
                    ref.watch(autoCaptureEnabledProvider)
                        ? 'Read bank SMS & payment notifications (On)'
                        : 'Turned off',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(
                      context,
                    ).pushNamed<void>(AppRouteNames.autoCaptureSettings);
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            const _SectionHeader(label: 'About'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.primary,
                ),
                titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Fynza'),
                subtitle: const Text('Expense tracker — v1.0.0'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

void _showCustomCurrencyDialog(
  BuildContext context, {
  required CustomCurrencyDetails? currentDetails,
  required Future<void> Function(CustomCurrencyDetails) onSave,
  required Future<void> Function() onDelete,
}) {
  final symbolCtrl = TextEditingController(text: currentDetails?.symbol ?? '');
  final codeCtrl = TextEditingController(text: currentDetails?.code ?? '');
  final nameCtrl = TextEditingController(text: currentDetails?.name ?? '');
  final formKey = GlobalKey<FormState>();

  showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: FadingScrollBoundary(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        size: 28,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Custom Currency',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enter your preferred currency details',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: symbolCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Symbol',
                        hintText: 'e.g.  kr,  \u20ba,  \u0e3f',
                        prefixIcon: Icon(Icons.paid_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Currency Code',
                        hintText: 'e.g.  NOK,  TRY,  THB',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Currency Name',
                        hintText: 'e.g.  Norwegian Krone',
                        prefixIcon: Icon(Icons.label_outline_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: () async {
                        if (formKey.currentState?.validate() ?? false) {
                          final details = CustomCurrencyDetails(
                            symbol: symbolCtrl.text.trim(),
                            code: codeCtrl.text.trim().toUpperCase(),
                            name: nameCtrl.text.trim(),
                          );
                          Navigator.of(ctx).pop();
                          await onSave(details);
                        }
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Save Currency',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (currentDetails != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await onDelete();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Delete Custom Currency',
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _CurrencyChip extends StatelessWidget {
  final String symbol;
  final String code;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _CurrencyChip({
    required this.symbol,
    required this.code,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final bgColor = isSelected
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerHighest;
    final borderColor = isSelected
        ? theme.colorScheme.primary
        : Colors.transparent;
    final fgColor = isSelected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null)
                Icon(icon, color: fgColor, size: 24)
              else
                Text(
                  symbol,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                code,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisibilityOption {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _VisibilityOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });
}

class _VisibilityGroup {
  final String? heading;
  final List<_VisibilityOption> options;

  const _VisibilityGroup({this.heading, required this.options});
}

class _ExpandableVisibilityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final bool showResetAction;
  final VoidCallback onShowAll;
  final List<_VisibilityGroup> groups;
  final Widget? footer;

  const _ExpandableVisibilityCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.showResetAction,
    required this.onShowAll,
    required this.groups,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onToggleExpanded,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(icon, color: theme.colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: isExpanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        if (showResetAction)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: onShowAll,
                              child: const Text('Show all'),
                            ),
                          ),
                        for (final group in groups) ...[
                          if (group.heading != null) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 4),
                              child: Text(
                                group.heading!,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                          for (final option in group.options)
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              secondary: Icon(
                                option.icon,
                                size: 20,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              title: Text(option.title),
                              subtitle: Text(option.subtitle),
                              value: option.value,
                              onChanged: option.onChanged,
                            ),
                        ],
                        ?footer,
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

String _layoutSummary(ScreenViewMode mode, int columns) {
  if (mode == ScreenViewMode.list) return 'List';
  if (columns == AppearancePreferences.responsiveGridColumns) {
    return 'Auto';
  }
  return '${columns}col';
}

class _LayoutCustomizationCard extends StatelessWidget {
  final String badgeLabel;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final ScreenViewMode budgetViewMode;
  final int budgetGridColumns;
  final ValueChanged<ScreenViewMode> onBudgetViewModeChanged;
  final ValueChanged<int> onBudgetGridColumnsChanged;
  final ScreenViewMode categoryViewMode;
  final int categoryGridColumns;
  final ValueChanged<ScreenViewMode> onCategoryViewModeChanged;
  final ValueChanged<int> onCategoryGridColumnsChanged;

  const _LayoutCustomizationCard({
    required this.badgeLabel,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.budgetViewMode,
    required this.budgetGridColumns,
    required this.onBudgetViewModeChanged,
    required this.onBudgetGridColumnsChanged,
    required this.categoryViewMode,
    required this.categoryGridColumns,
    required this.onCategoryViewModeChanged,
    required this.onCategoryGridColumnsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.view_quilt_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budgets & categories',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Choose a view and adjust grid columns',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeLabel,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ScreenLayoutSetting(
                          title: 'Budgets',
                          viewMode: budgetViewMode,
                          gridColumns: budgetGridColumns,
                          onViewModeChanged: onBudgetViewModeChanged,
                          onGridColumnsChanged: onBudgetGridColumnsChanged,
                        ),
                        const Divider(height: 28),
                        _ScreenLayoutSetting(
                          title: 'Categories',
                          viewMode: categoryViewMode,
                          gridColumns: categoryGridColumns,
                          onViewModeChanged: onCategoryViewModeChanged,
                          onGridColumnsChanged: onCategoryGridColumnsChanged,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ScreenLayoutSetting extends StatelessWidget {
  final String title;
  final ScreenViewMode viewMode;
  final int gridColumns;
  final ValueChanged<ScreenViewMode> onViewModeChanged;
  final ValueChanged<int> onGridColumnsChanged;

  const _ScreenLayoutSetting({
    required this.title,
    required this.viewMode,
    required this.gridColumns,
    required this.onViewModeChanged,
    required this.onGridColumnsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAuto = gridColumns == AppearancePreferences.responsiveGridColumns;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              viewMode == ScreenViewMode.list
                  ? 'List view'
                  : (isAuto ? 'Auto columns' : '$gridColumns columns'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FluidSegmentedControl<ScreenViewMode>(
            padding: EdgeInsets.zero,
            items: ScreenViewMode.values,
            selectedItem: viewMode,
            onSelectedItemChanged: onViewModeChanged,
            labelBuilder: (mode) => mode.label,
            iconBuilder: (mode) => mode == ScreenViewMode.list
                ? Icons.view_list_outlined
                : Icons.grid_view_rounded,
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: viewMode == ScreenViewMode.grid
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Columns per row',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isAuto) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Fits screen width',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FluidSegmentedControl<int>(
                          padding: EdgeInsets.zero,
                          items: AppearancePreferences.gridColumnOptions,
                          selectedItem: gridColumns,
                          onSelectedItemChanged: onGridColumnsChanged,
                          labelBuilder: (columns) =>
                              columns ==
                                  AppearancePreferences.responsiveGridColumns
                              ? 'Auto'
                              : '$columns',
                        ),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }
}

class _DashboardChartPicker extends StatelessWidget {
  final DashboardChartOption selectedOption;
  final ValueChanged<DashboardChartOption> onSelected;

  const _DashboardChartPicker({
    required this.selectedOption,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final option = await showModalBottomSheet<DashboardChartOption>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (context) =>
                _DashboardChartOptionSheet(selectedOption: selectedOption),
          );
          if (option != null) onSelected(option);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                _dashboardChartIcon(selectedOption),
                color: colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chart to display',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      selectedOption.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardChartOptionSheet extends StatelessWidget {
  final DashboardChartOption selectedOption;

  const _DashboardChartOptionSheet({required this.selectedOption});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose a dashboard chart',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.65,
            ),
            child: FadingScrollBoundary(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: DashboardChartOption.values.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisExtent: 86,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final option = DashboardChartOption.values[index];
                  final isSelected = option == selectedOption;
                  return Material(
                    color: isSelected
                        ? colorScheme.primaryContainer
                        : colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.outlineVariant,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey('dashboard-chart-${option.name}'),
                      onTap: () => Navigator.of(context).pop(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Icon(
                              _dashboardChartIcon(option),
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                option.label,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isSelected
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurface,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _dashboardChartIcon(DashboardChartOption option) => switch (option) {
  DashboardChartOption.spendingOverview => Icons.donut_large_outlined,
  DashboardChartOption.dailySpending => Icons.calendar_month_outlined,
  DashboardChartOption.monthlyCashFlow => Icons.bar_chart_rounded,
  DashboardChartOption.expenseTrend => Icons.show_chart_rounded,
  DashboardChartOption.categoryBreakdown => Icons.pie_chart_outline,
  DashboardChartOption.weekdaySpending => Icons.track_changes_outlined,
  DashboardChartOption.dailySpendingPattern => Icons.scatter_plot_outlined,
  DashboardChartOption.budgetUtilization =>
    Icons.account_balance_wallet_outlined,
};

class _CategoryIconShapeCard extends StatelessWidget {
  final CategoryIconShape selectedShape;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<CategoryIconShape> onSelected;

  const _CategoryIconShapeCard({
    required this.selectedShape,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            key: const Key('category-icon-shape-dropdown'),
            onTap: onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.category_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Category icon shape',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Applied across category icons in the app',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      selectedShape.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryIconShape.values
                          .map((shape) {
                            final isSelected = shape == selectedShape;
                            return Semantics(
                              button: true,
                              selected: isSelected,
                              label: '${shape.label} category icon shape',
                              child: InkWell(
                                key: ValueKey(
                                  'category-icon-shape-${shape.name}',
                                ),
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => onSelected(shape),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  curve: Curves.easeOutCubic,
                                  width: 82,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.secondaryContainer
                                        : theme.colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CategoryIcon(
                                        iconKey: 'restaurant',
                                        colorValue: theme.colorScheme.primary
                                            .toARGB32(),
                                        size: 36,
                                        shape: shape,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        shape.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: isSelected
                                                  ? theme
                                                        .colorScheme
                                                        .onSecondaryContainer
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          })
                          .toList(growable: false),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ThemeStyleCard extends StatelessWidget {
  final AppThemeStyle selectedStyle;
  final DynamicColorPalette? dynamicPalette;
  final bool amoledDark;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<AppThemeStyle> onSelectStyle;
  final ValueChanged<bool> onAmoledDarkChanged;

  const _ThemeStyleCard({
    required this.selectedStyle,
    required this.dynamicPalette,
    required this.amoledDark,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onSelectStyle,
    required this.onAmoledDarkChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDynamic = selectedStyle == AppThemeStyle.dynamic;
    final selectedSeed = Color(
      isDynamic && dynamicPalette != null
          ? dynamicPalette!.seedColorValue
          : selectedStyle.seedColorValue,
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggleExpanded,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.color_lens_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Style & colors',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Dynamic wallpaper or Material palette',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: selectedSeed,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          selectedStyle.label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: isExpanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            secondary: dynamicPalette != null
                                ? Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Color(
                                        dynamicPalette!.seedColorValue,
                                      ),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.colorScheme.outlineVariant,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.wallpaper_outlined,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                            title: const Text('Dynamic color'),
                            subtitle: Text(
                              dynamicPalette != null
                                  ? 'Match colors from your device wallpaper'
                                  : 'Uses device wallpaper on Android 8.1+ (Honey Amber fallback)',
                            ),
                            value: isDynamic,
                            onChanged: (enabled) => onSelectStyle(
                              enabled
                                  ? AppThemeStyle.dynamic
                                  : AppThemeStyle.amber,
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            secondary: Icon(
                              Icons.dark_mode_outlined,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            title: const Text('AMOLED dark'),
                            subtitle: const Text(
                              'Use a black background in dark mode with any palette',
                            ),
                            value: amoledDark,
                            onChanged: onAmoledDarkChanged,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Material palettes',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: AppThemeStyle.presetStyles.map((style) {
                              final isSelected = style == selectedStyle;
                              final swatchColor = Color(style.seedColorValue);
                              return IconButton(
                                key: ValueKey('theme-palette-${style.name}'),
                                tooltip: style.label,
                                onPressed: () => onSelectStyle(style),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  backgroundColor: swatchColor,
                                  foregroundColor:
                                      swatchColor.computeLuminance() > 0.42
                                      ? theme.colorScheme.onSurface
                                      : AppTheme.pureWhite,
                                ),
                                icon: Icon(
                                  isSelected ? Icons.check : Icons.circle,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FontCustomizationCard extends StatelessWidget {
  final AppearancePreferences appearance;
  final List<DeviceFontInfo> deviceFonts;
  final bool isDeviceFontsLoading;
  final bool isExpanded;
  final bool isAdvancedExpanded;
  final bool isPickingFont;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleAdvanced;
  final ValueChanged<AppFontOption> onSelectFontOption;
  final ValueChanged<DeviceFontInfo> onSelectDeviceFont;
  final VoidCallback onPickCustomFont;
  final VoidCallback onRemoveCustomFont;
  final ValueChanged<AppFontWeightOption> onWeightChanged;
  final ValueChanged<double> onFontScaleChanged;
  final ValueChanged<double> onLineHeightChanged;
  final ValueChanged<double> onLetterSpacingChanged;
  final VoidCallback onResetFont;

  const _FontCustomizationCard({
    required this.appearance,
    required this.deviceFonts,
    required this.isDeviceFontsLoading,
    required this.isExpanded,
    required this.isAdvancedExpanded,
    required this.isPickingFont,
    required this.onToggleExpanded,
    required this.onToggleAdvanced,
    required this.onSelectFontOption,
    required this.onSelectDeviceFont,
    required this.onPickCustomFont,
    required this.onRemoveCustomFont,
    required this.onWeightChanged,
    required this.onFontScaleChanged,
    required this.onLineHeightChanged,
    required this.onLetterSpacingChanged,
    required this.onResetFont,
  });

  TextStyle _fontPreviewStyle(ThemeData theme, String? fontFamily) {
    final base = theme.textTheme.bodyLarge;
    return TextStyle(
      inherit: false,
      fontFamily: fontFamily,
      fontSize: base?.fontSize ?? 16,
      fontWeight: FontWeight.w500,
      color: theme.colorScheme.onSurface,
    );
  }

  String _selectedDropdownKey() {
    if (appearance.fontOption == AppFontOption.custom &&
        appearance.hasCustomFont) {
      return 'custom';
    }
    if (appearance.fontOption == AppFontOption.device &&
        appearance.hasDeviceFont) {
      return 'device:${appearance.deviceFontPath}';
    }
    if (appearance.fontOption == AppFontOption.custom ||
        appearance.fontOption == AppFontOption.device) {
      return 'builtin:${AppFontOption.googleSans.name}';
    }
    return 'builtin:${appearance.fontOption.name}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveDeviceFonts = <DeviceFontInfo>[
      if (appearance.hasDeviceFont &&
          !deviceFonts.any((f) => f.filePath == appearance.deviceFontPath))
        DeviceFontInfo(
          filePath: appearance.deviceFontPath!,
          displayName: appearance.deviceFontName ?? 'Device Font',
          familyName: appearance.deviceFontFamily!,
        ),
      ...deviceFonts,
    ];
    final deviceFontByKey = <String, DeviceFontInfo>{
      for (final font in effectiveDeviceFonts) 'device:${font.filePath}': font,
    };
    final builtInByKey = <String, AppFontOption>{
      for (final option in AppFontOption.builtInFonts)
        'builtin:${option.name}': option,
    };
    final selectedKey = _selectedDropdownKey();
    final totalAvailableFonts =
        AppFontOption.builtInFonts.length +
        effectiveDeviceFonts.length +
        (appearance.hasCustomFont ? 1 : 0);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggleExpanded,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.font_download_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Font & typography',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Font family, custom font, size & spacing',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${appearance.activeFontDisplayName} • ${(appearance.fontScale * 100).round()}%',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: isExpanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Preview',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹ 12,450.00',
                                  style: theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Coffee & Snacks — Today, 4:30 PM',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Text(
                                'Font family',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                isDeviceFontsLoading
                                    ? 'Scanning device fonts...'
                                    : '$totalAvailableFonts fonts available',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              '${selectedKey}_${effectiveDeviceFonts.length}_${appearance.customFontFamily ?? ''}',
                            ),
                            initialValue: selectedKey,
                            isExpanded: true,
                            menuMaxHeight: 380,
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: [
                              for (final option in AppFontOption.builtInFonts)
                                DropdownMenuItem<String>(
                                  value: 'builtin:${option.name}',
                                  child: Text(
                                    option.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _fontPreviewStyle(
                                      theme,
                                      option.fontFamily,
                                    ),
                                  ),
                                ),
                              for (final font in effectiveDeviceFonts)
                                DropdownMenuItem<String>(
                                  value: 'device:${font.filePath}',
                                  child: Text(
                                    font.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _fontPreviewStyle(
                                      theme,
                                      font.familyName,
                                    ),
                                  ),
                                ),
                              if (appearance.hasCustomFont)
                                DropdownMenuItem<String>(
                                  value: 'custom',
                                  child: Text(
                                    appearance.customFontName ?? 'Custom Font',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _fontPreviewStyle(
                                      theme,
                                      appearance.customFontFamily,
                                    ),
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              if (value == 'custom') {
                                onSelectFontOption(AppFontOption.custom);
                                return;
                              }
                              final builtIn = builtInByKey[value];
                              if (builtIn != null) {
                                onSelectFontOption(builtIn);
                                return;
                              }
                              final deviceFont = deviceFontByKey[value];
                              if (deviceFont != null) {
                                onSelectDeviceFont(deviceFont);
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    onTap: onToggleAdvanced,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.tune_rounded,
                                            size: 18,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Advanced',
                                                  style: theme
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                                Text(
                                                  appearance.hasCustomFont
                                                      ? 'Custom font: ${appearance.customFontName}'
                                                      : 'Import custom .ttf / .otf font',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            isAdvancedExpanded
                                                ? Icons
                                                      .keyboard_arrow_up_rounded
                                                : Icons
                                                      .keyboard_arrow_down_rounded,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeInOut,
                                  alignment: Alignment.topCenter,
                                  child: isAdvancedExpanded
                                      ? Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            12,
                                            0,
                                            12,
                                            12,
                                          ),
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              OutlinedButton.icon(
                                                onPressed: isPickingFont
                                                    ? null
                                                    : onPickCustomFont,
                                                icon: isPickingFont
                                                    ? const SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                            ),
                                                      )
                                                    : const Icon(
                                                        Icons
                                                            .upload_file_outlined,
                                                      ),
                                                label: Text(
                                                  appearance.hasCustomFont
                                                      ? 'Change custom font'
                                                      : 'Import .ttf / .otf font',
                                                ),
                                              ),
                                              if (appearance.hasCustomFont)
                                                TextButton(
                                                  onPressed: onRemoveCustomFont,
                                                  child: const Text('Remove'),
                                                ),
                                            ],
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Font weight',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FluidSegmentedControl<AppFontWeightOption>(
                              padding: EdgeInsets.zero,
                              items: AppFontWeightOption.values,
                              selectedItem: appearance.fontWeight,
                              onSelectedItemChanged: onWeightChanged,
                              labelBuilder: (w) => w.label,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _AttributeSlider(
                            label: 'Font size',
                            valueLabel:
                                '${(appearance.fontScale * 100).round()}%',
                            value: appearance.fontScale,
                            min: AppearancePreferences.minFontScale,
                            max: AppearancePreferences.maxFontScale,
                            divisions: 9,
                            onChanged: onFontScaleChanged,
                          ),
                          _AttributeSlider(
                            label: 'Line height',
                            valueLabel:
                                '${appearance.lineHeightScale.toStringAsFixed(2)}x',
                            value: appearance.lineHeightScale,
                            min: AppearancePreferences.minLineHeightScale,
                            max: AppearancePreferences.maxLineHeightScale,
                            divisions: 11,
                            onChanged: onLineHeightChanged,
                          ),
                          _AttributeSlider(
                            label: 'Letter spacing',
                            valueLabel: appearance.letterSpacingOffset >= 0
                                ? '+${appearance.letterSpacingOffset.toStringAsFixed(1)}'
                                : appearance.letterSpacingOffset
                                      .toStringAsFixed(1),
                            value: appearance.letterSpacingOffset,
                            min: AppearancePreferences.minLetterSpacingOffset,
                            max: AppearancePreferences.maxLetterSpacingOffset,
                            divisions: 15,
                            onChanged: onLetterSpacingChanged,
                          ),
                          if (!appearance.hasDefaultTypography)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: onResetFont,
                                child: const Text('Reset font'),
                              ),
                            ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttributeSlider extends StatelessWidget {
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _AttributeSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              valueLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
