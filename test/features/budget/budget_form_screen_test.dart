import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/features/budget/presentation/views/budget_form_screen.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'BudgetFormScreen renders full-screen form with selector sheet and quick picks',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const categoryNames = ['Bills', 'Groceries', 'Transport', 'Dining'];

      final categories = List.generate(
        categoryNames.length,
        (index) => Category(
          id: index + 1,
          name: categoryNames[index],
          icon: 'restaurant',
          color: 0xFFE65100,
          isIncome: false,
        ),
      );

      BudgetFormResult? savedResult;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    savedResult = await Navigator.of(context)
                        .push<BudgetFormResult>(
                          MaterialPageRoute<BudgetFormResult>(
                            builder: (_) => BudgetFormScreen(
                              availableCategories: categories,
                              recentCategoryIds: const [4, 3, 2],
                              budgetedCategoryIds: const {4},
                            ),
                          ),
                        );
                  },
                  child: const Text('Open budget'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open budget'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(BudgetFormScreen), findsOneWidget);
      expect(find.text('New budget'), findsOneWidget);
      expect(find.text('Select a category'), findsOneWidget);

      final amountField = tester.widget<TextField>(find.byType(TextField).first);
      expect(amountField.decoration?.prefixText, endsWith(' '));
      expect(amountField.decoration?.prefixIcon, isNull);

      // Unbudgeted categories (Transport, Groceries, Bills) appear in quick picks ahead of budgeted Dining
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('Dining'), findsNothing);

      await tester.tap(find.byKey(const Key('budget_category_selector')));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.byKey(const Key('category_picker_search_field')),
        findsOneWidget,
      );
      expect(find.text('Budgeted'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('category_picker_search_field')),
        'Bills',
      );
      await tester.pumpAndSettle();
      final sheetBillsTile = find.descendant(
        of: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(GridView),
        ),
        matching: find.text('Bills'),
      );
      expect(sheetBillsTile, findsOneWidget);
      await tester.tap(sheetBillsTile);
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Bills'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('+500'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save budget'));
      await tester.tap(find.text('Save budget'));
      await tester.pumpAndSettle();

      expect(savedResult, isNotNull);
      expect(savedResult!.categoryId, 1);
      expect(savedResult!.amountLimitCents, 50000);
    },
  );
}
