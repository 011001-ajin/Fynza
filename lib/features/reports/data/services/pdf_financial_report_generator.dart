import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../shared/models/app_currency.dart';
import '../../domain/models/financial_report.dart';
import '../../domain/models/report_options.dart';
import '../../domain/services/financial_report_pdf_generator.dart';

class PdfFinancialReportGenerator implements FinancialReportPdfGenerator {
  const PdfFinancialReportGenerator();

  static const _ink = PdfColor(0.16, 0.18, 0.20);
  static const _mutedInk = PdfColor(0.43, 0.46, 0.49);
  static const _rule = PdfColor(0.87, 0.88, 0.89);
  static const _softFill = PdfColor(0.96, 0.965, 0.97);

  @override
  Future<Uint8List> generate({
    required FinancialReport report,
    required AppCurrency currency,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
    CustomCurrencyDetails? customCurrency,
  }) async {
    final fontData = await rootBundle.load('assets/fonts/GoogleSans.ttf');
    final font = pw.Font.ttf(fontData);
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font),
    );
    final colors = palette.chartColorValues.map(_pdfColor).toList();
    final accent = _pdfColor(palette.accentColorValue);
    final firstMonth = report.months.isEmpty ? null : report.months.first.month;
    final lastMonth = report.months.isEmpty ? null : report.months.last.month;

    document.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.fromLTRB(42, 42, 42, 42),
        ),
        footer: (context) => _footer(context),
        build: (context) => [
          _cover(
            report: report,
            currency: currency,
            customCurrency: customCurrency,
            charts: charts,
            colors: colors,
            accent: accent,
            firstMonth: firstMonth,
            lastMonth: lastMonth,
          ),
          for (final month in report.months)
            ..._monthPages(
              month: month,
              currency: currency,
              customCurrency: customCurrency,
              charts: charts,
              colors: colors,
              accent: accent,
            ),
        ],
      ),
    );

    return Uint8List.fromList(await document.save());
  }

  pw.Widget _cover({
    required FinancialReport report,
    required AppCurrency currency,
    required CustomCurrencyDetails? customCurrency,
    required Set<ReportChartOption> charts,
    required List<PdfColor> colors,
    required PdfColor accent,
    required DateTime? firstMonth,
    required DateTime? lastMonth,
  }) {
    final period = firstMonth == null || lastMonth == null
        ? 'No reporting period'
        : firstMonth.year == lastMonth.year &&
              firstMonth.month == lastMonth.month
        ? DateFormat('MMMM yyyy').format(firstMonth)
        : '${DateFormat('MMM yyyy').format(firstMonth)} – ${DateFormat('MMM yyyy').format(lastMonth)}';
    final trend = report.months
        .map(
          (month) => _ChartValue(
            label: DateFormat('MMM yy').format(month.month),
            value: month.expenseCents,
          ),
        )
        .toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'FYNZA  /  FINANCIAL REPORT',
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.1,
            color: _mutedInk,
          ),
        ),
        pw.SizedBox(height: 17),
        pw.Container(width: 38, height: 2, color: accent),
        pw.SizedBox(height: 16),
        pw.Text(
          'Financial report',
          style: pw.TextStyle(
            fontSize: 25,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Text(
          period,
          style: const pw.TextStyle(fontSize: 11, color: _mutedInk),
        ),
        pw.SizedBox(height: 25),
        _sectionTitle('Period summary'),
        pw.SizedBox(height: 12),
        pw.Row(
          children: [
            _summaryItem(
              'Income',
              _formatAmount(report.totalIncomeCents, currency, customCurrency),
            ),
            pw.SizedBox(width: 9),
            _summaryItem(
              'Expenses',
              _formatAmount(report.totalExpenseCents, currency, customCurrency),
            ),
            pw.SizedBox(width: 9),
            _summaryItem(
              'Net balance',
              _formatAmount(report.netBalanceCents, currency, customCurrency),
            ),
          ],
        ),
        if (charts.contains(ReportChartOption.expenseTrend) &&
            report.months.isNotEmpty) ...[
          pw.SizedBox(height: 25),
          _sectionTitle('Expense trend'),
          pw.SizedBox(height: 10),
          _trendChart(trend, colors.first),
        ],
        pw.SizedBox(height: 23),
        pw.Text(
          '${report.months.length} ${report.months.length == 1 ? 'month' : 'months'}'
          '  ·  ${report.months.fold<int>(0, (total, month) => total + month.transactions.length)} transactions',
          style: const pw.TextStyle(fontSize: 9, color: _mutedInk),
        ),
        pw.SizedBox(height: 5),
        pw.Text(
          'Amounts shown in ${currency == AppCurrency.custom ? customCurrency?.code ?? 'custom currency' : currency.code}.',
          style: const pw.TextStyle(fontSize: 8, color: _mutedInk),
        ),
      ],
    );
  }

  List<pw.Widget> _monthPages({
    required FinancialReportMonth month,
    required AppCurrency currency,
    required CustomCurrencyDetails? customCurrency,
    required Set<ReportChartOption> charts,
    required List<PdfColor> colors,
    required PdfColor accent,
  }) {
    final widgets = <pw.Widget>[
      pw.NewPage(),
      pw.SizedBox(height: 8),
      pw.Text(
        DateFormat('MMMM yyyy').format(month.month),
        style: pw.TextStyle(
          fontSize: 18,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
        ),
      ),
      pw.SizedBox(height: 3),
      pw.Text(
        '${month.transactions.length} ${month.transactions.length == 1 ? 'transaction' : 'transactions'}',
        style: const pw.TextStyle(fontSize: 9, color: _mutedInk),
      ),
      pw.SizedBox(height: 13),
      _sectionTitle('Monthly summary'),
      pw.SizedBox(height: 9),
      pw.Row(
        children: [
          _summaryItem(
            'Income',
            _formatAmount(month.incomeCents, currency, customCurrency),
          ),
          pw.SizedBox(width: 9),
          _summaryItem(
            'Expenses',
            _formatAmount(month.expenseCents, currency, customCurrency),
          ),
          pw.SizedBox(width: 9),
          _summaryItem(
            'Net balance',
            _formatAmount(month.netBalanceCents, currency, customCurrency),
          ),
        ],
      ),
    ];

    if (charts.contains(ReportChartOption.incomeVsExpenses)) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Income vs. expenses'),
        pw.SizedBox(height: 8),
        _cashFlowChart(month, currency, customCurrency, colors),
      ]);
    }
    if (charts.contains(ReportChartOption.spendingByCategory) &&
        month.expenseCategories.isNotEmpty) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Spending by category'),
        pw.SizedBox(height: 8),
        _categoryChart(month, currency, customCurrency, colors),
      ]);
    }
    if (charts.contains(ReportChartOption.weekdaySpending)) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Average spending by weekday'),
        pw.SizedBox(height: 8),
        _weekdayChart(month, currency, customCurrency, colors.first),
      ]);
    }
    if (charts.contains(ReportChartOption.dailySpendingPattern)) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Daily spending pattern'),
        pw.SizedBox(height: 8),
        _dailyPatternChart(month, colors.first),
        pw.SizedBox(height: 3),
        pw.Text(
          'Each point represents one day with transactions.',
          style: const pw.TextStyle(fontSize: 8, color: _mutedInk),
        ),
      ]);
    }
    if (charts.contains(ReportChartOption.dailySpendingHeatmap)) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Daily spending heatmap'),
        pw.SizedBox(height: 8),
        _heatmap(month, colors.first),
      ]);
    }
    if (charts.contains(ReportChartOption.budgetUtilization) &&
        month.budgets.isNotEmpty) {
      widgets.addAll([
        pw.SizedBox(height: 17),
        _sectionTitle('Budget utilization'),
        pw.SizedBox(height: 8),
        _budgetChart(month, currency, customCurrency, colors),
      ]);
    }

    widgets.addAll([
      pw.SizedBox(height: 20),
      _sectionTitle('Transactions'),
      pw.SizedBox(height: 8),
      _transactionTable(month, currency, customCurrency),
    ]);

    return widgets;
  }

  pw.Widget _sectionTitle(String title) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
        ),
      ),
      pw.SizedBox(height: 5),
      pw.Container(height: 0.6, color: _rule),
    ],
  );

  pw.Widget _summaryItem(String label, String amount) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: pw.BoxDecoration(
        color: _softFill,
        border: pw.Border.all(color: _rule, width: 0.5),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8, color: _mutedInk),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            amount,
            maxLines: 1,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ],
      ),
    ),
  );

  pw.Widget _cashFlowChart(
    FinancialReportMonth month,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
    List<PdfColor> colors,
  ) {
    final maximum = math.max(month.incomeCents, month.expenseCents);
    return pw.Column(
      children: [
        _barRow(
          label: 'Income',
          value: month.incomeCents,
          maximum: maximum,
          color: colors[0],
          amount: _formatAmount(month.incomeCents, currency, customCurrency),
        ),
        pw.SizedBox(height: 6),
        _barRow(
          label: 'Expenses',
          value: month.expenseCents,
          maximum: maximum,
          color: colors.length > 1 ? colors[1] : colors.first,
          amount: _formatAmount(month.expenseCents, currency, customCurrency),
        ),
      ],
    );
  }

  pw.Widget _categoryChart(
    FinancialReportMonth month,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
    List<PdfColor> colors,
  ) {
    final categories = month.expenseCategories.take(8).toList();
    final maximum = categories.fold<int>(
      0,
      (largest, category) => math.max(largest, category.amountCents),
    );
    return pw.Column(
      children: [
        for (var index = 0; index < categories.length; index++) ...[
          if (index > 0) pw.SizedBox(height: 5),
          _barRow(
            label: categories[index].name,
            value: categories[index].amountCents,
            maximum: maximum,
            color: colors[index % colors.length],
            amount: _formatAmount(
              categories[index].amountCents,
              currency,
              customCurrency,
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _weekdayChart(
    FinancialReportMonth month,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
    PdfColor color,
  ) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final maximum = month.weekdayAverageExpenseCents.fold<int>(
      0,
      (largest, value) => math.max(largest, value),
    );
    return pw.Column(
      children: [
        for (var index = 0; index < weekdays.length; index++) ...[
          if (index > 0) pw.SizedBox(height: 4),
          _barRow(
            label: weekdays[index],
            value: month.weekdayAverageExpenseCents[index],
            maximum: maximum,
            color: color,
            amount: _formatAmount(
              month.weekdayAverageExpenseCents[index],
              currency,
              customCurrency,
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _budgetChart(
    FinancialReportMonth month,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
    List<PdfColor> colors,
  ) => pw.Column(
    children: [
      for (var index = 0; index < month.budgets.length; index++) ...[
        if (index > 0) pw.SizedBox(height: 7),
        _barRow(
          label: month.budgets[index].categoryName,
          value: month.budgets[index].spentCents,
          maximum: month.budgets[index].limitCents,
          color: colors[index % colors.length],
          amount:
              '${_formatAmount(month.budgets[index].spentCents, currency, customCurrency)}'
              ' / ${_formatAmount(month.budgets[index].limitCents, currency, customCurrency)}',
        ),
      ],
    ],
  );

  pw.Widget _barRow({
    required String label,
    required int value,
    required int maximum,
    required PdfColor color,
    required String amount,
  }) {
    final ratio = maximum <= 0 ? 0.0 : (value / maximum).clamp(0.0, 1.0);
    return pw.Row(
      children: [
        pw.SizedBox(
          width: 84,
          child: pw.Text(
            label,
            maxLines: 1,
            style: const pw.TextStyle(fontSize: 8, color: _ink),
          ),
        ),
        pw.Expanded(
          child: pw.LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: _softFill,
            valueColor: color,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.SizedBox(
          width: 96,
          child: pw.Text(
            amount,
            maxLines: 1,
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 8, color: _mutedInk),
          ),
        ),
      ],
    );
  }

  pw.Widget _trendChart(List<_ChartValue> values, PdfColor color) {
    final maximum = values.fold<int>(
      0,
      (largest, value) => math.max(largest, value.value),
    );
    final labelInterval = math.max(1, (values.length / 8).ceil());
    final labels = [
      for (var index = 0; index < values.length; index++)
        if (index % labelInterval == 0) values[index].label,
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          height: 74,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              for (var index = 0; index < 3; index++) {
                final y = (size.y / 2) * index;
                canvas.setStrokeColor(_rule);
                canvas.setLineWidth(0.45);
                canvas.drawLine(0, y, size.x, y);
                canvas.strokePath();
              }
              if (values.isEmpty) return;
              final points = <PdfPoint>[];
              for (var index = 0; index < values.length; index++) {
                final x = values.length == 1
                    ? size.x / 2
                    : size.x * index / (values.length - 1);
                final y =
                    size.y -
                    (maximum == 0 ? 0 : values[index].value / maximum) *
                        (size.y - 8) -
                    4;
                points.add(PdfPoint(x, y));
              }
              canvas.setStrokeColor(color);
              canvas.setLineWidth(1.6);
              canvas.moveTo(points.first.x, points.first.y);
              for (final point in points.skip(1)) {
                canvas.lineTo(point.x, point.y);
              }
              canvas.strokePath();
              canvas.setFillColor(color);
              for (final point in points) {
                canvas.drawEllipse(point.x - 1.7, point.y - 1.7, 3.4, 3.4);
                canvas.fillPath();
              }
            },
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          labels.join('   '),
          maxLines: 1,
          style: const pw.TextStyle(fontSize: 7, color: _mutedInk),
        ),
      ],
    );
  }

  pw.Widget _dailyPatternChart(FinancialReportMonth month, PdfColor color) {
    final days = month.dailySpending
        .where((day) => day.transactionCount > 0)
        .toList();
    final maxCount = days.fold<int>(
      0,
      (maximum, day) => math.max(maximum, day.transactionCount),
    );
    final maxSpend = days.fold<int>(
      0,
      (maximum, day) => math.max(maximum, day.expenseCents),
    );

    return pw.SizedBox(
      height: 84,
      child: pw.CustomPaint(
        painter: (canvas, size) {
          canvas.setStrokeColor(_rule);
          canvas.setLineWidth(0.5);
          canvas.drawLine(0, size.y - 1, size.x, size.y - 1);
          canvas.strokePath();
          for (final day in days) {
            final x =
                size.x *
                (day.date.day - 1) /
                math.max(1, month.dailySpending.length - 1);
            final y =
                size.y -
                (maxSpend == 0 ? 0 : day.expenseCents / maxSpend) *
                    (size.y - 10) -
                3;
            final radius =
                1.8 + (day.transactionCount / math.max(1, maxCount)) * 2.2;
            canvas.setFillColor(color);
            canvas.drawEllipse(x - radius, y - radius, radius * 2, radius * 2);
            canvas.fillPath();
          }
        },
      ),
    );
  }

  pw.Widget _heatmap(FinancialReportMonth month, PdfColor color) {
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final daysInMonth = month.dailySpending.length;
    final firstDayOffset =
        DateTime(month.month.year, month.month.month, 1).weekday - 1;
    final weekCount = ((firstDayOffset + daysInMonth + 6) / 7).floor();
    final maxSpend = month.dailySpending.fold<int>(
      0,
      (maximum, day) => math.max(maximum, day.expenseCents),
    );

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          children: [
            for (final label in weekdays)
              pw.Container(
                width: 14,
                height: 13,
                alignment: pw.Alignment.center,
                child: pw.Text(
                  label,
                  style: const pw.TextStyle(fontSize: 7, color: _mutedInk),
                ),
              ),
          ],
        ),
        pw.SizedBox(width: 3),
        for (var week = 0; week < weekCount; week++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(right: 3),
            child: pw.Column(
              children: [
                for (var weekday = 0; weekday < 7; weekday++)
                  _heatCell(
                    dayIndex: week * 7 + weekday - firstDayOffset,
                    daysInMonth: daysInMonth,
                    month: month,
                    maximum: maxSpend,
                    color: color,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  pw.Widget _heatCell({
    required int dayIndex,
    required int daysInMonth,
    required FinancialReportMonth month,
    required int maximum,
    required PdfColor color,
  }) {
    if (dayIndex < 0 || dayIndex >= daysInMonth) {
      return pw.SizedBox(width: 14, height: 13);
    }
    final amount = month.dailySpending[dayIndex].expenseCents;
    final intensity = maximum == 0 ? 0.0 : amount / maximum;
    return pw.Container(
      width: 11,
      height: 10,
      margin: const pw.EdgeInsets.all(1),
      decoration: pw.BoxDecoration(
        color: amount == 0 ? _softFill : color.shade(0.42 - intensity * 0.28),
        border: pw.Border.all(color: _rule, width: 0.35),
        borderRadius: pw.BorderRadius.circular(2),
      ),
    );
  }

  pw.Widget _transactionTable(
    FinancialReportMonth month,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
  ) {
    if (month.transactions.isEmpty) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 10),
        child: pw.Text(
          'No transactions for this month.',
          style: const pw.TextStyle(fontSize: 9, color: _mutedInk),
        ),
      );
    }
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _softFill),
        children: [
          _tableCell('Date', header: true),
          _tableCell('Category', header: true),
          _tableCell('Type', header: true),
          _tableCell('Amount', header: true, alignRight: true),
        ],
      ),
      for (final item in month.transactions)
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _rule, width: 0.35)),
          ),
          children: [
            _tableCell(DateFormat('dd MMM').format(item.transaction.date)),
            _tableCell(item.category.name),
            _tableCell(
              item.transaction.type.name == 'income' ? 'Income' : 'Expense',
            ),
            _tableCell(
              _formatAmount(item.transaction.amount, currency, customCurrency),
              alignRight: true,
            ),
          ],
        ),
    ];

    return pw.Table(
      columnWidths: {
        0: const pw.FixedColumnWidth(47),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FixedColumnWidth(48),
        3: const pw.FixedColumnWidth(91),
      },
      children: rows,
    );
  }

  pw.Widget _tableCell(
    String value, {
    bool header = false,
    bool alignRight = false,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
    child: pw.Text(
      value,
      maxLines: 1,
      textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
      style: pw.TextStyle(
        fontSize: header ? 8 : 7.5,
        fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: header ? _mutedInk : _ink,
      ),
    ),
  );

  pw.Widget _footer(pw.Context context) => pw.Container(
    alignment: pw.Alignment.centerRight,
    margin: const pw.EdgeInsets.only(top: 10),
    padding: const pw.EdgeInsets.only(top: 5),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _rule, width: 0.5)),
    ),
    child: pw.Text(
      'Fynza  ·  ${context.pageNumber}',
      style: const pw.TextStyle(fontSize: 8, color: _mutedInk),
    ),
  );

  String _formatAmount(
    int cents,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
  ) => currency == AppCurrency.custom && customCurrency != null
      ? customCurrency.format(cents)
      : currency.format(cents);

  PdfColor _pdfColor(int value) => PdfColor(
    ((value >> 16) & 0xFF) / 255,
    ((value >> 8) & 0xFF) / 255,
    (value & 0xFF) / 255,
  );
}

class _ChartValue {
  final String label;
  final int value;

  const _ChartValue({required this.label, required this.value});
}
