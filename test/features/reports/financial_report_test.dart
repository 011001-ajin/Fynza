import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/features/budget/domain/models/budget.dart';
import 'package:fynza/features/reports/data/services/pdf_financial_report_generator.dart';
import 'package:fynza/features/reports/domain/models/financial_report.dart';
import 'package:fynza/features/reports/domain/models/report_options.dart';
import 'package:fynza/shared/models/app_currency.dart';
import 'package:fynza/shared/models/budget_overview.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:fynza/shared/models/transaction_type.dart';
import 'package:fynza/shared/models/transaction_with_category.dart';
import 'package:fynza/features/transactions/domain/models/transaction.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('aggregates totals and preserves empty months in a selected range', () {
    final groceries = _item(
      id: 1,
      date: DateTime(2026, 1, 8),
      amount: 1250,
      type: TransactionType.expense,
      categoryId: 1,
      categoryName: 'Groceries',
      categoryColor: 0xFFE65100,
    );
    final income = _item(
      id: 2,
      date: DateTime(2026, 1, 15),
      amount: 50000,
      type: TransactionType.income,
      categoryId: 2,
      categoryName: 'Salary',
      categoryColor: 0xFF00875A,
    );
    final transport = _item(
      id: 3,
      date: DateTime(2026, 3, 3),
      amount: 800,
      type: TransactionType.expense,
      categoryId: 1,
      categoryName: 'Groceries',
      categoryColor: 0xFFE65100,
    );

    final report = FinancialReport.fromTransactions(
      transactions: [groceries, income, transport],
      startMonth: DateTime(2026, 1),
      endMonth: DateTime(2026, 3),
    );

    expect(report.months, hasLength(3));
    expect(report.months[1].transactions, isEmpty);
    expect(report.totalIncomeCents, 50000);
    expect(report.totalExpenseCents, 2050);
    expect(report.netBalanceCents, 47950);
    expect(report.months.first.expenseCategories.single.amountCents, 1250);
    expect(report.months.last.expenseCategories.single.name, 'Groceries');
    expect(report.months.first.dailySpending[7].transactionCount, 1);
    expect(report.months.first.dailySpending[14].transactionCount, 0);
    expect(report.months.first.weekdayAverageExpenseCents[3], 250);
  });

  testWidgets('generates a readable PDF document with the bundled font', (
    tester,
  ) async {
    final report = FinancialReport.fromTransactions(
      transactions: [
        _item(
          id: 1,
          date: DateTime(2026, 1, 8),
          amount: 1250,
          type: TransactionType.expense,
          categoryId: 1,
          categoryName: 'Groceries',
          categoryColor: 0xFFE65100,
        ),
      ],
      startMonth: DateTime(2026, 1),
      endMonth: DateTime(2026, 1),
      budgetsByMonth: {
        2026 * 12 + 1: [
          BudgetOverview(
            budget: const Budget(
              id: 1,
              categoryId: 1,
              amountLimit: 2000,
              month: 1,
              year: 2026,
            ),
            category: const Category(
              id: 1,
              name: 'Groceries',
              icon: 'category',
              color: 0xFFE65100,
              isIncome: false,
            ),
            spentCents: 1250,
          ),
        ],
      },
    );

    final bytes = await const PdfFinancialReportGenerator().generate(
      report: report,
      currency: AppCurrency.inr,
      charts: ReportChartOption.values.toSet(),
      palette: ReportColorPalette.mutedSage,
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}

TransactionWithCategory _item({
  required int id,
  required DateTime date,
  required int amount,
  required TransactionType type,
  required int categoryId,
  required String categoryName,
  required int categoryColor,
}) {
  return TransactionWithCategory(
    transaction: Transaction(
      id: id,
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      createdAt: date,
    ),
    category: Category(
      id: categoryId,
      name: categoryName,
      icon: 'category',
      color: categoryColor,
      isIncome: type == TransactionType.income,
    ),
  );
}
