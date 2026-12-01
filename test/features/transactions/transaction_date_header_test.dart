import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/features/transactions/presentation/widgets/transaction_date_header.dart';

void main() {
  group('TransactionDateHeader Widget Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets('renders date title and positive net total', (tester) async {
      final now = DateTime.now();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: Scaffold(
              body: TransactionDateHeader(date: now, netAmountCents: 5000),
            ),
          ),
        ),
      );

      expect(find.textContaining('Today'), findsOneWidget);
      expect(find.text(r'+$ 50.00'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(r'+$ 50.00')).style?.color,
        AppTheme.incomeAmountColor(Brightness.light),
      );
    });

    testWidgets('renders negative net total formatted correctly', (
      tester,
    ) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: Scaffold(
              body: TransactionDateHeader(
                date: yesterday,
                netAmountCents: -2550,
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('Yesterday'), findsOneWidget);
      expect(find.text(r'-$ 25.50'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(r'-$ 25.50')).style?.color,
        AppTheme.expenseAmountColor(Brightness.light),
      );
    });

    testWidgets('uses the dark income amount shade', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: TransactionDateHeader(
                date: DateTime.now(),
                netAmountCents: 5000,
              ),
            ),
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.text(r'+$ 50.00')).style?.color,
        AppTheme.incomeAmountColor(Brightness.dark),
      );
    });
  });
}
