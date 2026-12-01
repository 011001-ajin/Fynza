import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/data/repositories/financial_report_repository_impl.dart';
import 'package:fynza/features/budget/domain/repositories/budget_repository.dart';
import 'package:fynza/features/reports/domain/models/financial_report.dart';
import 'package:fynza/features/reports/domain/models/report_options.dart';
import 'package:fynza/features/reports/domain/repositories/financial_report_repository.dart';
import 'package:fynza/features/reports/domain/services/financial_report_pdf_generator.dart';
import 'package:fynza/features/reports/domain/services/report_file_sharer.dart';
import 'package:fynza/features/transactions/domain/models/transaction.dart';
import 'package:fynza/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fynza/shared/domain/repositories/currency_repository.dart';
import 'package:fynza/shared/models/app_currency.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:fynza/shared/models/transaction_type.dart';
import 'package:fynza/shared/models/transaction_with_category.dart';
import 'package:fynza/shared/models/budget_overview.dart';

void main() {
  test('loads selected whole months, creates PDF, and shares it', () async {
    final transactions = _FakeTransactionRepository([
      _item(id: 1, date: DateTime(2026, 1, 4), amount: 1200),
      _item(id: 2, date: DateTime(2026, 2, 8), amount: 2400),
    ]);
    final generator = _FakePdfGenerator();
    final budgetRepository = _FakeBudgetRepository();
    final sharer = _FakeReportFileSharer();
    final repository = FinancialReportRepositoryImpl(
      transactions,
      budgetRepository,
      _FakeCurrencyRepository(),
      generator,
      sharer,
    );

    final fileName = await repository.sharePdf(
      startMonth: DateTime(2026, 1),
      endMonth: DateTime(2026, 2),
      charts: const {ReportChartOption.expenseTrend},
      palette: ReportColorPalette.softBlue,
    );

    expect(transactions.startDate, DateTime(2026, 1));
    expect(
      transactions.endDate,
      DateTime(2026, 3).subtract(const Duration(microseconds: 1)),
    );
    expect(generator.report?.months, hasLength(2));
    expect(generator.charts, {ReportChartOption.expenseTrend});
    expect(generator.palette, ReportColorPalette.softBlue);
    expect(budgetRepository.requestedMonths, isEmpty);
    expect(sharer.fileName, fileName);
    expect(sharer.bytes, Uint8List.fromList([37, 80, 68, 70]));
  });

  test('loads monthly budgets when budget utilization is selected', () async {
    final budgetRepository = _FakeBudgetRepository();
    final repository = FinancialReportRepositoryImpl(
      _FakeTransactionRepository([
        _item(id: 1, date: DateTime(2026, 1, 4), amount: 1200),
      ]),
      budgetRepository,
      _FakeCurrencyRepository(),
      _FakePdfGenerator(),
      _FakeReportFileSharer(),
    );

    await repository.sharePdf(
      startMonth: DateTime(2026, 1),
      endMonth: DateTime(2026, 1),
      charts: const {ReportChartOption.budgetUtilization},
      palette: ReportColorPalette.mutedSage,
    );

    expect(budgetRepository.requestedMonths, [DateTime(2026, 1)]);
  });

  test('reports an empty transaction set without sharing a file', () async {
    final sharer = _FakeReportFileSharer();
    final repository = FinancialReportRepositoryImpl(
      _FakeTransactionRepository(const []),
      _FakeBudgetRepository(),
      _FakeCurrencyRepository(),
      _FakePdfGenerator(),
      sharer,
    );

    await expectLater(
      repository.sharePdf(
        startMonth: DateTime(2026, 1),
        endMonth: DateTime(2026, 1),
        charts: const {},
        palette: ReportColorPalette.mutedSage,
      ),
      throwsA(isA<FinancialReportNoDataException>()),
    );
    expect(sharer.fileName, isNull);
  });
}

class _FakeBudgetRepository extends Fake implements BudgetRepository {
  final requestedMonths = <DateTime>[];

  @override
  Stream<List<BudgetOverview>> watchBudgetOverviews({
    required int month,
    required int year,
  }) {
    requestedMonths.add(DateTime(year, month));
    return Stream.value(const []);
  }
}

class _FakeTransactionRepository extends Fake implements TransactionRepository {
  final List<TransactionWithCategory> items;
  DateTime? startDate;
  DateTime? endDate;

  _FakeTransactionRepository(this.items);

  @override
  Stream<List<TransactionWithCategory>> watchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
    TransactionType? type,
  }) {
    this.startDate = startDate;
    this.endDate = endDate;
    return Stream.value(items);
  }
}

class _FakeCurrencyRepository extends Fake implements CurrencyRepository {
  @override
  AppCurrency getCurrency() => AppCurrency.usd;

  @override
  CustomCurrencyDetails? getCustomDetails() => null;
}

class _FakePdfGenerator implements FinancialReportPdfGenerator {
  FinancialReport? report;
  Set<ReportChartOption>? charts;
  ReportColorPalette? palette;

  @override
  Future<Uint8List> generate({
    required FinancialReport report,
    required AppCurrency currency,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
    CustomCurrencyDetails? customCurrency,
  }) async {
    this.report = report;
    this.charts = charts;
    this.palette = palette;
    return Uint8List.fromList([37, 80, 68, 70]);
  }
}

class _FakeReportFileSharer implements ReportFileSharer {
  Uint8List? bytes;
  String? fileName;

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    this.bytes = bytes;
    this.fileName = fileName;
  }
}

TransactionWithCategory _item({
  required int id,
  required DateTime date,
  required int amount,
}) {
  return TransactionWithCategory(
    transaction: Transaction(
      id: id,
      amount: amount,
      type: TransactionType.expense,
      categoryId: 1,
      date: date,
      createdAt: date,
    ),
    category: const Category(
      id: 1,
      name: 'Food',
      icon: 'restaurant',
      color: 0xFFE65100,
      isIncome: false,
    ),
  );
}
