import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/shared/models/app_theme_style.dart';
import 'package:fynza/shared/widgets/spring_progress_bar.dart';

void main() {
  group('SpringProgressBar Widget Tests', () {
    testWidgets(
      'uses the expense color only when budget is exceeded',
      (tester) async {
        final sageTheme = AppTheme.buildLightTheme(style: AppThemeStyle.sage);

        Future<Color?> pumpAndReadColor(
          double value, {
          bool isOverBudget = false,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: sageTheme,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 200,
                    child: SpringProgressBar(
                      value: value,
                      isOverBudget: isOverBudget,
                      height: 10,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          return tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .color;
        }

        final expenseColor = AppTheme.expenseAmountColor(Brightness.light);
        expect(await pumpAndReadColor(0.5), sageTheme.colorScheme.primary);
        expect(await pumpAndReadColor(0.85), sageTheme.colorScheme.tertiary);
        expect(
          await pumpAndReadColor(1.0, isOverBudget: true),
          expenseColor,
        );

        final trackColor = tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .backgroundColor;
        expect(trackColor, sageTheme.colorScheme.surfaceContainerHighest);
      },
    );

    testWidgets('uses error color when value exceeds 1', (tester) async {
      final theme = AppTheme.buildLightTheme(style: AppThemeStyle.amber);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: SpringProgressBar(value: 1.25, height: 10),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(SpringProgressBar), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .color,
        AppTheme.expenseAmountColor(Brightness.light),
      );
    });
  });
}
