import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/shared/widgets/spring_progress_bar.dart';

void main() {
  group('SpringProgressBar Widget Tests', () {
    testWidgets('renders progress bar with clamped value', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: SpringProgressBar(value: 0.5, height: 10),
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
        AppTheme.incomeAmountColor(Brightness.light),
      );
    });

    testWidgets('uses the expense shade when over budget', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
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
