import '../../features/budget/domain/repositories/budget_repository.dart';
import '../../features/reports/domain/models/financial_report.dart';
import '../../features/reports/domain/models/report_options.dart';
import '../../features/reports/domain/repositories/financial_report_repository.dart';
import '../../features/reports/domain/services/financial_report_pdf_generator.dart';
import '../../features/reports/domain/services/report_file_sharer.dart';
import '../../shared/domain/repositories/currency_repository.dart';
import '../../features/transactions/domain/repositories/transaction_repository.dart';
import '../../shared/models/budget_overview.dart';

class FinancialReportRepositoryImpl implements FinancialReportRepository {
  final TransactionRepository _transactions;
  final BudgetRepository _budgets;
  final CurrencyRepository _currency;
  final FinancialReportPdfGenerator _pdfGenerator;
  final ReportFileSharer _fileSharer;

  const FinancialReportRepositoryImpl(
    this._transactions,
    this._budgets,
    this._currency,
    this._pdfGenerator,
    this._fileSharer,
  );

  @override
  Future<String> sharePdf({
    DateTime? startMonth,
    DateTime? endMonth,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
  }) async {
    if ((startMonth == null) != (endMonth == null)) {
      throw ArgumentError('Both report month boundaries must be provided.');
    }

    final startDate = startMonth == null
        ? null
        : DateTime(startMonth.year, startMonth.month);
    final endDate = endMonth == null
        ? null
        : DateTime(
            endMonth.year,
            endMonth.month + 1,
          ).subtract(const Duration(microseconds: 1));
    final transactions = await _transactions
        .watchTransactions(startDate: startDate, endDate: endDate)
        .first;
    if (transactions.isEmpty) {
      throw const FinancialReportNoDataException();
    }

    final sortedTransactions = List.of(transactions)
      ..sort((a, b) => a.transaction.date.compareTo(b.transaction.date));
    final resolvedStart =
        startDate ?? sortedTransactions.first.transaction.date;
    final resolvedEnd = endDate ?? sortedTransactions.last.transaction.date;
    final reportStart = DateTime(resolvedStart.year, resolvedStart.month);
    final reportEnd = DateTime(resolvedEnd.year, resolvedEnd.month);
    final budgetsByMonth = <int, List<BudgetOverview>>{};
    if (charts.contains(ReportChartOption.budgetUtilization)) {
      final months = <DateTime>[];
      var month = reportStart;
      while (!month.isAfter(reportEnd)) {
        months.add(month);
        month = DateTime(month.year, month.month + 1);
      }
      final monthlyBudgets = await Future.wait(
        months.map(
          (date) => _budgets
              .watchBudgetOverviews(month: date.month, year: date.year)
              .first,
        ),
      );
      for (var index = 0; index < months.length; index++) {
        budgetsByMonth[months[index].year * 12 + months[index].month] =
            monthlyBudgets[index];
      }
    }

    final report = FinancialReport.fromTransactions(
      transactions: transactions,
      startMonth: resolvedStart,
      endMonth: resolvedEnd,
      budgetsByMonth: budgetsByMonth,
    );

    final currency = _currency.getCurrency();
    final bytes = await _pdfGenerator.generate(
      report: report,
      currency: currency,
      charts: charts,
      palette: palette,
      customCurrency: _currency.getCustomDetails(),
    );
    final fileName =
        'fynza_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
    await _fileSharer.sharePdf(bytes: bytes, fileName: fileName);
    return fileName;
  }
}
