import 'dart:typed_data';

import '../../../../shared/models/app_currency.dart';
import '../models/financial_report.dart';
import '../models/report_options.dart';

abstract interface class FinancialReportPdfGenerator {
  Future<Uint8List> generate({
    required FinancialReport report,
    required AppCurrency currency,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
    CustomCurrencyDetails? customCurrency,
  });
}
