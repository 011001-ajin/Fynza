import '../models/report_options.dart';

abstract interface class FinancialReportRepository {
  Future<String> sharePdf({
    DateTime? startMonth,
    DateTime? endMonth,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
  });
}

class FinancialReportNoDataException implements Exception {
  const FinancialReportNoDataException();

  @override
  String toString() => 'No transactions found for the selected period.';
}
