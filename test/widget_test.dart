import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/settings/presentation/views/settings_screen.dart';
import 'package:fynza/main.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
import 'package:fynza/shared/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders main scaffold and switches navigation tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    // Verify Dashboard tab is displayed initially
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Net balance'), findsOneWidget);
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);

    // Scroll to Budgets card from dashboard and tap it
    await tester.ensureVisible(find.text('Budgets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();

    expect(find.text('No Budgets Set'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Scroll to Categories card from dashboard and tap it
    await tester.ensureVisible(find.text('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();

    expect(find.text('Expenses'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(_destinationFinder(tester, Icons.receipt_long_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Transactions'), findsWidgets);

    await tester.tap(_destinationFinder(tester, Icons.insights_outlined));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Stats')),
      findsOneWidget,
    );
    expect(find.text('Income vs expenses'), findsOneWidget);

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);

    await testDb.close();
  });

  testWidgets('Uses navigation rail on expanded screens', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(_destinationFinder(tester, Icons.insights_outlined));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Stats')),
      findsOneWidget,
    );

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);

    await testDb.close();
  });

  testWidgets('Appearance adds optional budget and category navigation tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();
    final settingsScrollable = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('App navigation'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('App navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App navigation'));
    await tester.pumpAndSettle();

    for (final option in ['Budget navigation tab', 'Category navigation tab']) {
      expect(find.text(option), findsOneWidget);
      await tester.ensureVisible(find.text(option));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }

    var navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.destinations, hasLength(6));

    await tester.tap(_destinationFinder(tester, Icons.pie_chart_outline));
    await tester.pumpAndSettle();
    navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.selectedIndex, 3);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Budgets')),
      findsOneWidget,
    );

    await tester.tap(_destinationFinder(tester, Icons.category_outlined));
    await tester.pumpAndSettle();
    navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.selectedIndex, 4);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Categories'),
      ),
      findsOneWidget,
    );

    await testDb.close();
  });

  testWidgets('Dashboard and navigation access stays exclusive and reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();
    final settingsScrollable = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Dashboard layout'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('Dashboard layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dashboard layout'));
    await tester.pumpAndSettle();

    Future<void> toggle(String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        250,
        scrollable: settingsScrollable.first,
      );
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    AppearancePreferences preferences() => ProviderScope.containerOf(
      tester.element(find.byType(FynzaApp)),
    ).read(appearancePreferencesProvider);

    await toggle('Transactions shortcut');
    await toggle('Stats shortcut');
    expect(preferences().showDashboardTransactionsShortcut, isTrue);
    expect(preferences().showTransactionsNavigationShortcut, isFalse);
    expect(preferences().showDashboardStatsShortcut, isTrue);
    expect(preferences().showStatsNavigationShortcut, isFalse);
    await tester.scrollUntilVisible(
      find.text('App navigation'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('App navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App navigation'));
    await tester.pumpAndSettle();

    await tester.tap(_destinationFinder(tester, Icons.dashboard_outlined));
    await tester.pumpAndSettle();
    for (final destination in ['Transactions', 'Stats']) {
      await tester.ensureVisible(find.widgetWithText(ListTile, destination));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, destination));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text(destination),
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('App navigation'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('App navigation'));
    await tester.pumpAndSettle();
    if (find.text('Transactions navigation tab').evaluate().isEmpty) {
      await tester.tap(find.text('App navigation'));
      await tester.pumpAndSettle();
    }
    await toggle('Transactions navigation tab');
    expect(preferences().showDashboardTransactionsShortcut, isFalse);
    expect(preferences().showTransactionsNavigationShortcut, isTrue);
    expect(preferences().showDashboardStatsShortcut, isTrue);
    expect(preferences().showStatsNavigationShortcut, isFalse);

    await tester.tap(_destinationFinder(tester, Icons.dashboard_outlined));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Transactions'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Stats'), findsOneWidget);
    expect(
      _destinationFinder(tester, Icons.receipt_long_outlined),
      findsOneWidget,
    );
    expect(_destinationFinder(tester, Icons.insights_outlined), findsNothing);

    await testDb.close();
  });

  testWidgets('Settings stays fixed in navigation', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'app_appearance_preferences',
      '{"showSettingsNavigationShortcut":false,"showDashboardSettingsShortcut":true}',
    );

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

    expect(_destinationFinder(tester, Icons.settings_outlined), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Settings'), findsNothing);

    await tester.tap(_destinationFinder(tester, Icons.settings_outlined));
    await tester.pumpAndSettle();
    final settingsScrollable = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Dashboard layout'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('Dashboard layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dashboard layout'));
    await tester.pumpAndSettle();
    expect(find.text('Settings shortcut'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('App navigation'),
      250,
      scrollable: settingsScrollable.first,
    );
    await tester.ensureVisible(find.text('App navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App navigation'));
    await tester.pumpAndSettle();
    expect(find.text('Settings navigation tab'), findsNothing);
    expect(_destinationFinder(tester, Icons.settings), findsOneWidget);

    await testDb.close();
  });

  testWidgets('Clicking floating action button opens TransactionFormScreen', (
    tester,
  ) async {
    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();

    expect(find.text('New transaction'), findsOneWidget);

    await testDb.close();
  });

  testWidgets('Capture Inbox button is hidden when auto-capture is disabled', (
    tester,
  ) async {
    final testDb = AppDatabase.forTesting(NativeDatabase.memory());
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

    // Verify Capture Inbox button is NOT rendered on the dashboard
    expect(find.byTooltip('Capture Inbox'), findsNothing);

    await testDb.close();
  });
}

Finder _destinationFinder(WidgetTester tester, IconData icon) {
  final navigationBar = find.byType(NavigationBar);
  final navigationRail = find.byType(NavigationRail);
  final navigation = navigationBar.evaluate().isNotEmpty
      ? navigationBar
      : navigationRail;
  return find.descendant(of: navigation, matching: find.byIcon(icon));
}
