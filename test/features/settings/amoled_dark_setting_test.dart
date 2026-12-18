import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/core/services/currency_service.dart'
    show sharedPreferencesProvider;
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/settings/presentation/views/settings_screen.dart';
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

  testWidgets('AMOLED dark switch works with the selected color palette', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            final appearance = ref.watch(appearancePreferencesProvider);
            return MaterialApp(
              theme: AppTheme.buildLightTheme(style: appearance.themeStyle),
              darkTheme: AppTheme.buildDarkTheme(
                style: appearance.themeStyle,
                amoledDark: appearance.amoledDark,
              ),
              home: const SettingsScreen(),
            );
          },
        ),
      ),
    );
    await _pumpUi(tester);

    await tester.tap(find.text('Style & colors'));
    await _pumpUi(tester);
    await tester.tap(find.byTooltip('Sage Green'));
    await _pumpUi(tester);
    await tester.tap(find.text('AMOLED dark'));
    await _pumpUi(tester);

    var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.darkTheme?.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(app.darkTheme?.colorScheme.surfaceContainerLow, isNot(Colors.black));
    final primary = app.darkTheme!.colorScheme.primary.toARGB32();
    expect((primary >> 8) & 0xFF, greaterThan((primary >> 16) & 0xFF));

    await tester.tap(find.text('AMOLED dark'));
    await _pumpUi(tester);
    app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.darkTheme?.scaffoldBackgroundColor, isNot(Colors.black));
    expect(preferences.getString('app_appearance_preferences'), isNot(null));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}
