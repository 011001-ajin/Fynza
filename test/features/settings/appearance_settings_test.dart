import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:fynza/core/di/database_provider.dart' show databaseProvider;
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/core/services/custom_font_service.dart';
import 'package:fynza/core/services/dynamic_color_service.dart';
import 'package:fynza/core/services/system_font_service.dart';
import 'package:fynza/core/services/theme_service.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/dashboard/presentation/view_models/dashboard_notifier.dart';
import 'package:fynza/features/dashboard/presentation/views/dashboard_screen.dart';
import 'package:fynza/features/dashboard/presentation/widgets/dashboard_chart.dart';
import 'package:fynza/features/settings/presentation/views/settings_screen.dart';
import 'package:fynza/features/statistics/presentation/views/statistics_screen.dart';
import 'package:fynza/features/statistics/presentation/view_models/statistics_providers.dart';
import 'package:fynza/features/statistics/domain/models/statistics_summary.dart';
import 'package:fynza/shared/domain/repositories/dashboard_overview_repository.dart';
import 'package:fynza/shared/models/app_font_settings.dart';
import 'package:fynza/shared/models/app_theme_mode.dart';
import 'package:fynza/shared/models/app_theme_style.dart';
import 'package:fynza/shared/models/dashboard_chart_option.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
import 'package:fynza/shared/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCustomFontService extends CustomFontService {
  bool removed = false;

  @override
  Future<CustomFontInfo?> pickAndInstallCustomFont() async {
    return const CustomFontInfo(
      filePath: '/tmp/MyCustomFont.ttf',
      displayName: 'MyCustomFont',
      familyName: 'FynzaCustomFont_test',
    );
  }

  @override
  Future<void> removeCustomFont(String? filePath) async {
    removed = true;
  }
}

class _FakeDynamicColorService extends DynamicColorService {
  @override
  Future<DynamicColorPalette?> getDynamicColorPalette() async {
    return const DynamicColorPalette(
      seedColorValue: 0xFF3366CC,
      lightSurfaceValue: 0xFFF4F7FC,
      darkSurfaceValue: 0xFF141820,
    );
  }
}

class _FakeSystemFontService extends SystemFontService {
  @override
  Future<List<DeviceFontInfo>> loadAvailableDeviceFontsForPreview() async {
    return const [
      DeviceFontInfo(
        filePath: '/system/fonts/ComingSoon-Regular.ttf',
        displayName: 'Coming Soon',
        familyName: 'FynzaDeviceFont_ComingSoon',
      ),
      DeviceFontInfo(
        filePath: '/system/fonts/DancingScript-Regular.ttf',
        displayName: 'Dancing Script',
        familyName: 'FynzaDeviceFont_DancingScript',
      ),
    ];
  }

  @override
  Future<bool> ensureDeviceFontLoaded(DeviceFontInfo font) async => true;
}

class _SettingsTestApp extends ConsumerWidget {
  const _SettingsTestApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearancePreferencesProvider);
    final dynamicPalette = ref.watch(dynamicColorPaletteProvider);
    final themeMode = switch (ref.watch(themeModeProvider)) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
    return MaterialApp(
      theme: AppTheme.buildLightTheme(
        style: appearance.themeStyle,
        dynamicPalette: dynamicPalette,
        fontFamily: appearance.effectiveFontFamily,
        fontWeight: appearance.fontWeight,
        letterSpacingOffset: appearance.letterSpacingOffset,
        lineHeightScale: appearance.lineHeightScale,
      ),
      darkTheme: AppTheme.buildDarkTheme(
        style: appearance.themeStyle,
        dynamicPalette: dynamicPalette,
        amoledDark: appearance.amoledDark,
        fontFamily: appearance.effectiveFontFamily,
        fontWeight: appearance.fontWeight,
        letterSpacingOffset: appearance.letterSpacingOffset,
        lineHeightScale: appearance.lineHeightScale,
      ),
      themeMode: themeMode,
      home: const SettingsScreen(),
    );
  }
}

class _AppearanceScreensApp extends ConsumerWidget {
  const _AppearanceScreensApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearancePreferencesProvider);
    final dynamicPalette = ref.watch(dynamicColorPaletteProvider);
    return MaterialApp(
      theme: AppTheme.buildLightTheme(
        style: appearance.themeStyle,
        dynamicPalette: dynamicPalette,
        fontFamily: appearance.effectiveFontFamily,
        fontWeight: appearance.fontWeight,
        letterSpacingOffset: appearance.letterSpacingOffset,
        lineHeightScale: appearance.lineHeightScale,
      ),
      darkTheme: AppTheme.buildDarkTheme(
        style: appearance.themeStyle,
        dynamicPalette: dynamicPalette,
        amoledDark: appearance.amoledDark,
        fontFamily: appearance.effectiveFontFamily,
        fontWeight: appearance.fontWeight,
        letterSpacingOffset: appearance.letterSpacingOffset,
        lineHeightScale: appearance.lineHeightScale,
      ),
      home: const _AppearanceScreensScaffold(),
    );
  }
}

class _AppearanceScreensScaffold extends StatefulWidget {
  const _AppearanceScreensScaffold();

  @override
  State<_AppearanceScreensScaffold> createState() =>
      _AppearanceScreensScaffoldState();
}

class _AppearanceScreensScaffoldState
    extends State<_AppearanceScreensScaffold> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(onNavigateToTransactions: () {}),
          const StatisticsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _EmptyDashboardRepository implements DashboardOverviewRepository {
  @override
  Stream<DashboardSummary> watchDashboardSummary({
    required int month,
    required int year,
  }) => Stream.value(const DashboardSummary.empty());

  @override
  Future<void> drainCaptureQueue() async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ThemeService defaults to system and persists theme mode', () async {
    final prefs = await SharedPreferences.getInstance();
    final service = ThemeService(prefs);

    expect(service.getThemeMode(), AppThemeMode.system);

    await service.setThemeMode(AppThemeMode.dark);
    expect(service.getThemeMode(), AppThemeMode.dark);

    await service.setThemeMode(AppThemeMode.light);
    expect(service.getThemeMode(), AppThemeMode.light);
  });

  test('ThemeService persists and restores AppearancePreferences', () async {
    final prefs = await SharedPreferences.getInstance();
    final service = ThemeService(prefs);

    expect(service.getAppearancePreferences(), const AppearancePreferences());

    const custom = AppearancePreferences(
      themeStyle: AppThemeStyle.sage,
      amoledDark: true,
      fontOption: AppFontOption.serif,
      fontScale: 1.15,
      fontWeight: AppFontWeightOption.medium,
      letterSpacingOffset: 0.3,
      lineHeightScale: 1.2,
      showDashboardNetBalance: false,
      showDashboardSpendingChart: false,
      showDashboardTransactionsShortcut: true,
      showDashboardStatsShortcut: true,
      showBudgetNavigationShortcut: true,
      showCategoryNavigationShortcut: true,
      showTransactionsNavigationShortcut: false,
      showStatsNavigationShortcut: false,
      dashboardChartOption: DashboardChartOption.budgetUtilization,
      showStatsHeatmap: false,
      showStatsRadarChart: false,
      budgetViewMode: ScreenViewMode.list,
      budgetGridColumns: 4,
      categoryViewMode: ScreenViewMode.grid,
      categoryGridColumns: 2,
      categoryIconShape: CategoryIconShape.hexagon,
    );
    await service.setAppearancePreferences(custom);
    expect(service.getAppearancePreferences(), custom);
  });

  test(
    'older appearance settings retain responsive screen layout defaults',
    () {
      final preferences = AppearancePreferences.decode(
        '{"showDashboardHeader":false}',
      );

      expect(preferences.showDashboardHeader, isFalse);
      expect(preferences.budgetViewMode, ScreenViewMode.grid);
      expect(
        preferences.budgetGridColumns,
        AppearancePreferences.responsiveGridColumns,
      );
      expect(
        preferences.categoryGridColumns,
        AppearancePreferences.responsiveGridColumns,
      );
      expect(preferences.showBudgetNavigationShortcut, isFalse);
      expect(preferences.showCategoryNavigationShortcut, isFalse);
      expect(preferences.showTransactionsNavigationShortcut, isTrue);
      expect(preferences.showStatsNavigationShortcut, isTrue);
      expect(preferences.showDashboardTransactionsShortcut, isFalse);
      expect(preferences.showDashboardStatsShortcut, isFalse);
      expect(
        preferences
            .copyWith(budgetGridColumns: 1, categoryGridColumns: 8)
            .budgetGridColumns,
        2,
      );
      expect(
        preferences.copyWith(categoryGridColumns: 8).categoryGridColumns,
        4,
      );
      expect(preferences.categoryIconShape, CategoryIconShape.roundedSquare);
    },
  );

  testWidgets(
    'Style & colors and Font & typography sections customize app theme, font, custom font, and attributes',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final fakeFontService = _FakeCustomFontService();
      final fakeSystemFontService = _FakeSystemFontService();
      final fakeDynamicService = _FakeDynamicColorService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            customFontServiceProvider.overrideWithValue(fakeFontService),
            systemFontServiceProvider.overrideWithValue(fakeSystemFontService),
            dynamicColorServiceProvider.overrideWithValue(fakeDynamicService),
          ],
          child: const _SettingsTestApp(),
        ),
      );
      await _pumpUi(tester);

      final settingsScrollable = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Category icon shape'),
        250,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.byKey(const Key('category-icon-shape-dropdown')));
      await _pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey('category-icon-shape-hexagon')),
      );
      await _pumpUi(tester);
      expect(
        AppearancePreferences.decode(
          prefs.getString('app_appearance_preferences'),
        ).categoryIconShape,
        CategoryIconShape.hexagon,
      );

      // Default style is Honey Amber with Google Sans
      MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.scaffoldBackgroundColor,
        Color(AppThemeStyle.amber.lightScaffoldValue),
      );
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'Google Sans');

      // Expand Style & colors and pick Sage Green
      await tester.drag(settingsScrollable.first, const Offset(0, 2400));
      await _pumpUi(tester);
      await tester.ensureVisible(find.text('Style & colors'));
      await _pumpUi(tester);
      await tester.tap(find.text('Style & colors'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.byTooltip('Sage Green'));
      await _pumpUi(tester);
      await tester.tap(find.byTooltip('Sage Green'));
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.scaffoldBackgroundColor,
        Color(AppThemeStyle.sage.lightScaffoldValue),
      );

      // Toggle Dynamic color ON and verify wallpaper palette applies
      await tester.ensureVisible(find.text('Dynamic color'));
      await _pumpUi(tester);
      await tester.tap(find.text('Dynamic color'));
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF4F7FC));
      expect(
        app.darkTheme?.scaffoldBackgroundColor,
        isNot(const Color(0xFF141820)),
      );
      final dynamicDarkSurface = app.darkTheme!.scaffoldBackgroundColor
          .toARGB32();
      expect(
        dynamicDarkSurface & 0xFF,
        greaterThan((dynamicDarkSurface >> 16) & 0xFF),
      );

      // Expand Font & typography, select Serif and device font from dropdown, Bold, and import custom font from Advanced
      await tester.ensureVisible(find.text('Font & typography'));
      await _pumpUi(tester);
      await tester.tap(find.text('Font & typography'));
      await _pumpUi(tester);

      // Import button is hidden inside Advanced by default
      expect(find.text('Import .ttf / .otf font'), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
      expect(find.text('18 fonts available'), findsOneWidget);

      // Open font family dropdown and check preview styles on font names
      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await _pumpUi(tester);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await _pumpUi(tester);

      expect(
        tester.widget<Text>(find.text('System Default').last).style?.fontFamily,
        isNull,
      );
      expect(
        tester
            .widget<Text>(find.text('Sans Serif Light').last)
            .style
            ?.fontFamily,
        'sans-serif-light',
      );

      final dropdownScrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Serif'),
        150,
        scrollable: dropdownScrollable,
      );
      await _pumpUi(tester);

      expect(
        tester.widget<Text>(find.text('Serif').last).style?.fontFamily,
        'serif',
      );
      await tester.scrollUntilVisible(
        find.text('Monospace'),
        150,
        scrollable: dropdownScrollable,
      );
      await _pumpUi(tester);
      expect(
        tester.widget<Text>(find.text('Monospace').last).style?.fontFamily,
        'monospace',
      );
      await tester.scrollUntilVisible(
        find.text('Cursive'),
        150,
        scrollable: dropdownScrollable,
      );
      await _pumpUi(tester);
      expect(
        tester.widget<Text>(find.text('Cursive').last).style?.fontFamily,
        'cursive',
      );

      await tester.scrollUntilVisible(
        find.text('Serif'),
        -150,
        scrollable: dropdownScrollable,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Serif').last);
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'serif');

      // Select a discovered device font from the dropdown
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await _pumpUi(tester);
      await tester.scrollUntilVisible(
        find.text('Dancing Script'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await _pumpUi(tester);
      expect(
        tester.widget<Text>(find.text('Dancing Script').last).style?.fontFamily,
        'FynzaDeviceFont_DancingScript',
      );
      await tester.tap(find.text('Dancing Script').last);
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.textTheme.bodyMedium?.fontFamily,
        'FynzaDeviceFont_DancingScript',
      );

      await tester.ensureVisible(find.text('Bold'));
      await _pumpUi(tester);
      await tester.tap(find.text('Bold'));
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.textTheme.bodyMedium?.fontWeight, FontWeight.w600);

      // Expand Advanced option below dropdown to import custom font
      await tester.ensureVisible(find.text('Advanced'));
      await _pumpUi(tester);
      await tester.tap(find.text('Advanced'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Import .ttf / .otf font'));
      await _pumpUi(tester);
      await tester.tap(find.text('Import .ttf / .otf font'));
      await _pumpUi(tester);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.textTheme.bodyMedium?.fontFamily,
        'FynzaCustomFont_test',
      );
      expect(find.text('MyCustomFont'), findsOneWidget);

      // Remove custom font
      await tester.ensureVisible(find.text('Remove'));
      await _pumpUi(tester);
      await tester.tap(find.text('Remove'));
      await _pumpUi(tester);
      expect(fakeFontService.removed, isTrue);

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'Google Sans');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'Appearance toggles customize Dashboard and Stats sections and reset works',
    (tester) async {
      tester.view.physicalSize = const Size(420, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            dynamicColorServiceProvider.overrideWithValue(
              _FakeDynamicColorService(),
            ),
            dashboardNotifierProvider.overrideWith(
              (ref) => DashboardNotifier(_EmptyDashboardRepository()),
            ),
            statisticsSummaryProvider(now.year).overrideWith(
              (ref) => Stream.value(
                StatisticsSummary.fromTransactions(
                  year: now.year,
                  transactions: const [],
                ),
              ),
            ),
            statisticsBudgetsProvider(
              DateTime(now.year, now.month),
            ).overrideWith((ref) => Stream.value([])),
          ],
          child: const _AppearanceScreensApp(),
        ),
      );
      await _pumpUi(tester);
      final settingsScrollable = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      );

      // Open Settings -> expand Dashboard layout and Stats & charts
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await _pumpUi(tester);

      await tester.scrollUntilVisible(
        find.text('Dashboard layout'),
        250,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Dashboard layout'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Net balance card'));
      await _pumpUi(tester);
      await tester.tap(find.text('Net balance card'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Chart to display'));
      await _pumpUi(tester);
      await tester.tap(find.text('Chart to display'));
      await _pumpUi(tester);
      expect(find.text('Choose a dashboard chart'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('dashboard-chart-monthlyCashFlow')),
      );
      await _pumpUi(tester);
      expect(find.text('Income vs expenses'), findsOneWidget);
      expect(
        AppearancePreferences.decode(
          prefs.getString('app_appearance_preferences'),
        ).dashboardChartOption,
        DashboardChartOption.monthlyCashFlow,
      );

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await _pumpUi(tester);
      expect(
        find.descendant(
          of: find.byType(DashboardScreen),
          matching: find.text('Monthly cash flow'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Dashboard chart'));
      await _pumpUi(tester);
      await tester.tap(find.text('Dashboard chart'));
      await _pumpUi(tester);

      await tester.scrollUntilVisible(
        find.text('Stats & charts'),
        250,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Stats & charts'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Income metric'));
      await _pumpUi(tester);
      await tester.tap(find.text('Income metric'));
      await _pumpUi(tester);

      await tester.scrollUntilVisible(
        find.text('Daily spending heatmap'),
        150,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Daily spending heatmap'));
      await _pumpUi(tester);

      // Verify Dashboard reflects hidden sections
      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await _pumpUi(tester);
      expect(find.text('Net balance'), findsNothing);
      expect(find.text('Spending overview'), findsNothing);
      expect(find.byType(DashboardChart), findsNothing);
      expect(find.text('Expense'), findsOneWidget);

      // Verify Stats reflects hidden heatmap and income metric
      await tester.tap(find.byIcon(Icons.insights_outlined));
      await _pumpUi(tester);
      final statsScreen = find.byType(StatisticsScreen);
      final metricsWrap = find
          .descendant(of: statsScreen, matching: find.byType(Wrap))
          .first;
      expect(
        find.descendant(of: statsScreen, matching: find.text('Daily spending')),
        findsNothing,
      );
      expect(
        find.descendant(of: metricsWrap, matching: find.text('Income')),
        findsNothing,
      );
      expect(
        find.descendant(of: metricsWrap, matching: find.text('Expenses')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: statsScreen,
          matching: find.text('Monthly cash flow'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await _pumpUi(tester);
      await tester.drag(settingsScrollable.first, const Offset(0, 1200));
      await _pumpUi(tester);
      await tester.scrollUntilVisible(
        find.text('Budgets & categories'),
        250,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Budgets & categories'));
      await _pumpUi(tester);

      await tester.ensureVisible(find.text('Budgets'));
      await _pumpUi(tester);
      await tester.tap(find.text('List').first);
      await _pumpUi(tester);
      await tester.scrollUntilVisible(
        find.text('Categories'),
        150,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      expect(find.text('Columns per row'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('4'),
        100,
        scrollable: settingsScrollable.first,
      );
      await tester.tap(find.text('4'));
      await _pumpUi(tester);

      final savedLayouts = AppearancePreferences.decode(
        prefs.getString('app_appearance_preferences'),
      );
      expect(savedLayouts.budgetViewMode, ScreenViewMode.list);
      expect(savedLayouts.categoryViewMode, ScreenViewMode.grid);
      expect(savedLayouts.categoryGridColumns, 4);

      // Reset appearance from Settings
      await tester.scrollUntilVisible(
        find.text('Reset appearance'),
        250,
        scrollable: settingsScrollable.first,
      );
      await _pumpUi(tester);
      await tester.tap(find.text('Reset appearance'));
      await _pumpUi(tester);

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await _pumpUi(tester);
      expect(find.text('Net balance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'SettingsScreen renders Appearance section below Currency and updates app theme mode',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = await SharedPreferences.getInstance();
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            databaseProvider.overrideWithValue(database),
          ],
          child: const _SettingsTestApp(),
        ),
      );
      await _pumpUi(tester);

      // Verify Appearance appears above Data, with export below Data and storage.
      final currencyY = tester.getTopLeft(find.text('Currency Setting')).dy;
      final appearanceY = tester.getTopLeft(find.text('Appearance')).dy;
      final dataY = tester.getTopLeft(find.text('Data')).dy;
      final dataAndStorageY = tester
          .getTopLeft(find.text('Data and storage'))
          .dy;
      final importY = tester.getTopLeft(find.text('Import transactions')).dy;
      final reportY = tester
          .getTopLeft(find.text('Export financial report'))
          .dy;
      expect(appearanceY, greaterThan(currencyY));
      expect(dataY, greaterThan(appearanceY));
      expect(dataAndStorageY, greaterThan(dataY));
      expect(importY, greaterThan(dataAndStorageY));
      expect(reportY, greaterThan(importY));

      await tester.tap(find.text('Import transactions'));
      await _pumpUi(tester);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Import transactions'),
        ),
        findsOneWidget,
      );
      expect(find.text('Choose CSV or XLSX file'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await _pumpUi(tester);

      // Initially follows system
      MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(
        find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.text('Follow device theme'),
        ),
        findsOneWidget,
      );

      // Select Dark theme
      await tester.tap(find.text('Dark'));
      await _pumpUi(tester);
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(prefs.getString('app_theme_mode'), 'dark');
      expect(find.text('Always use dark theme'), findsOneWidget);

      // Select Light theme
      await tester.tap(find.text('Light'));
      await _pumpUi(tester);
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');
      expect(find.text('Always use light theme'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}

Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}
