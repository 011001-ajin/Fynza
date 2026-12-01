import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/core/services/custom_font_service.dart';
import 'package:fynza/core/services/dynamic_color_service.dart';
import 'package:fynza/core/services/theme_service.dart';
import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/settings/presentation/views/settings_screen.dart';
import 'package:fynza/features/statistics/presentation/views/statistics_screen.dart';
import 'package:fynza/main.dart';
import 'package:fynza/shared/models/app_font_settings.dart';
import 'package:fynza/shared/models/app_theme_mode.dart';
import 'package:fynza/shared/models/app_theme_style.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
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

void main() {
  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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
      fontOption: AppFontOption.serif,
      fontScale: 1.15,
      fontWeight: AppFontWeightOption.medium,
      letterSpacingOffset: 0.3,
      lineHeightScale: 1.2,
      showDashboardNetBalance: false,
      showDashboardSpendingChart: false,
      showStatsHeatmap: false,
      showStatsRadarChart: false,
    );
    await service.setAppearancePreferences(custom);
    expect(service.getAppearancePreferences(), custom);
  });

  testWidgets(
    'Style & colors and Font & typography sections customize app theme, font, custom font, and attributes',
    (tester) async {
      tester.view.physicalSize = const Size(420, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final testDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(testDb.close);
      final prefs = await SharedPreferences.getInstance();
      final fakeFontService = _FakeCustomFontService();
      final fakeDynamicService = _FakeDynamicColorService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(testDb),
            sharedPreferencesProvider.overrideWithValue(prefs),
            customFontServiceProvider.overrideWithValue(fakeFontService),
            dynamicColorServiceProvider.overrideWithValue(fakeDynamicService),
          ],
          child: const FynzaApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      // Default style is Honey Amber with Google Sans
      MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.scaffoldBackgroundColor,
        Color(AppThemeStyle.amber.lightScaffoldValue),
      );
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'Google Sans');

      // Expand Style & colors and pick Sage Green
      await tester.ensureVisible(find.text('Style & colors'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Style & colors'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sage Green'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sage Green'));
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.scaffoldBackgroundColor,
        Color(AppThemeStyle.sage.lightScaffoldValue),
      );

      // Toggle Dynamic color ON and verify wallpaper palette applies
      await tester.ensureVisible(find.text('Dynamic color'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dynamic color'));
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF4F7FC));
      expect(app.darkTheme?.scaffoldBackgroundColor, const Color(0xFF141820));

      // Expand Font & typography, select Serif, Bold, and import custom font
      await tester.ensureVisible(find.text('Font & typography'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Font & typography'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Serif'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Serif'));
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'serif');

      await tester.ensureVisible(find.text('Bold'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bold'));
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.textTheme.bodyMedium?.fontWeight, FontWeight.w600);

      // Import custom font
      await tester.ensureVisible(find.text('Import .ttf / .otf font'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import .ttf / .otf font'));
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme?.textTheme.bodyMedium?.fontFamily,
        'FynzaCustomFont_test',
      );
      expect(find.text('MyCustomFont'), findsOneWidget);

      // Remove custom font
      await tester.ensureVisible(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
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

      final testDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(testDb.close);
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(testDb),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const FynzaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Settings -> expand Dashboard layout and Stats & charts
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Dashboard layout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dashboard layout'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Net balance card'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Net balance card'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Spending overview chart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spending overview chart'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Stats & charts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stats & charts'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Income metric'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Income metric'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Daily spending heatmap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily spending heatmap'));
      await tester.pumpAndSettle();

      // Verify Dashboard reflects hidden sections
      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Net balance'), findsNothing);
      expect(find.text('Spending overview'), findsNothing);
      expect(find.text('Expense'), findsOneWidget);

      // Verify Stats reflects hidden heatmap and income metric
      await tester.tap(find.byIcon(Icons.insights_outlined));
      await tester.pumpAndSettle();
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

      // Reset appearance from Settings
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Reset appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset appearance'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Net balance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'SettingsScreen renders Appearance section below Currency and updates app theme mode',
    (tester) async {
      tester.view.physicalSize = const Size(420, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final testDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(testDb.close);
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(testDb),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const FynzaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Settings tab
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      // Verify Appearance appears below Currency Setting and above Data & Storage
      final currencyY = tester.getTopLeft(find.text('Currency Setting')).dy;
      final appearanceY = tester.getTopLeft(find.text('Appearance')).dy;
      final storageY = tester.getTopLeft(find.text('Data & Storage')).dy;
      expect(appearanceY, greaterThan(currencyY));
      expect(storageY, greaterThan(appearanceY));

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
      await tester.pumpAndSettle();
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(prefs.getString('app_theme_mode'), 'dark');
      expect(find.text('Always use dark theme'), findsOneWidget);

      // Select Light theme
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');
      expect(find.text('Always use light theme'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
