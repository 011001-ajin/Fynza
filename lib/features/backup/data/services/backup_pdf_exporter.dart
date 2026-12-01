import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../shared/models/app_currency.dart';
import '../models/backup_dto.dart';

class BackupPdfExporter {
  static const _ink = PdfColor(0.16, 0.18, 0.20);
  static const _muted = PdfColor(0.43, 0.46, 0.49);
  static const _rule = PdfColor(0.87, 0.88, 0.89);
  static const _headerFill = PdfColor(0.95, 0.96, 0.97);

  Future<Uint8List> generate(
    BackupEnvelopeDto envelope, {
    required AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
  }) async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/GoogleSans.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font),
    );
    final data = envelope.data;
    final categoryNames = {
      for (final category in data.categories) category.id: category.name,
    };

    document.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.fromLTRB(36, 36, 36, 42),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Fynza backup  ·  ${context.pageNumber}',
            style: const pw.TextStyle(fontSize: 8, color: _muted),
          ),
        ),
        build: (context) => [
          pw.Text(
            'FYNZA  /  DATA BACKUP',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.1,
              color: _muted,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Financial data snapshot',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Created ${DateFormat('d MMM yyyy, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(envelope.createdAt, isUtc: true).toLocal())}',
            style: const pw.TextStyle(fontSize: 9, color: _muted),
          ),
          pw.SizedBox(height: 18),
          _section('Summary'),
          _table(
            ['Item', 'Count'],
            [
              ['Categories', '${data.categories.length}'],
              ['Transactions', '${data.transactions.length}'],
              ['Budgets', '${data.budgets.length}'],
              ['Captured transactions', '${data.capturedTransactions.length}'],
              ['Counterparty rules', '${data.counterpartyRules.length}'],
            ],
          ),
          if (data.preferences.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('App settings & customizations'),
            pw.Text(
              'This reference section is not restorable from a PDF. Use a structured backup format to restore settings.',
              style: const pw.TextStyle(fontSize: 8, color: _muted),
            ),
            _table(
              ['Setting', 'Value'],
              [
                for (final entry in data.preferences.entries)
                  [
                    _displayPreferenceName(entry.key),
                    _displayPreferenceValue(entry.key, entry.value),
                  ],
              ],
            ),
          ],
          if (data.categories.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('Categories'),
            _table(
              ['Category', 'Type', 'Icon', 'Color'],
              [
                for (final category in data.categories)
                  [
                    category.name,
                    category.isIncome ? 'Income' : 'Expense',
                    category.icon,
                    '#${category.color.toRadixString(16).padLeft(8, '0').toUpperCase()}',
                  ],
              ],
            ),
          ],
          if (data.budgets.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('Budgets'),
            _table(
              ['Category', 'Month', 'Limit'],
              [
                for (final budget in data.budgets)
                  [
                    categoryNames[budget.categoryId] ??
                        'Category ${budget.categoryId}',
                    '${budget.month}/${budget.year}',
                    _formatAmount(budget.amountLimit, currency, customCurrency),
                  ],
              ],
            ),
          ],
          if (data.transactions.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('Transactions'),
            _table(
              ['Date', 'Category', 'Type', 'Amount', 'Note'],
              [
                for (final transaction in data.transactions)
                  [
                    DateFormat('dd MMM yyyy').format(
                      DateTime.fromMillisecondsSinceEpoch(
                        transaction.date,
                        isUtc: true,
                      ).toLocal(),
                    ),
                    categoryNames[transaction.categoryId] ??
                        'Category ${transaction.categoryId}',
                    transaction.type,
                    _formatAmount(transaction.amount, currency, customCurrency),
                    transaction.note ?? '',
                  ],
              ],
            ),
          ],
          if (data.capturedTransactions.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('Captured transactions'),
            _table(
              ['Received', 'Sender', 'Amount', 'Status', 'Reference'],
              [
                for (final item in data.capturedTransactions)
                  [
                    DateFormat('dd MMM yyyy').format(
                      DateTime.fromMillisecondsSinceEpoch(
                        item.occurredAt,
                        isUtc: true,
                      ).toLocal(),
                    ),
                    item.sender,
                    _formatAmount(item.amountCents, currency, customCurrency),
                    item.status,
                    item.reference ?? '',
                  ],
              ],
            ),
          ],
          if (data.counterpartyRules.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _section('Counterparty rules'),
            _table(
              ['Counterparty', 'Category'],
              [
                for (final rule in data.counterpartyRules)
                  [
                    rule.normalizedCounterparty,
                    categoryNames[rule.categoryId] ??
                        'Category ${rule.categoryId}',
                  ],
              ],
            ),
          ],
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  pw.Widget _section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 11,
        fontWeight: pw.FontWeight.bold,
        color: _ink,
      ),
    ),
  );

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    if (rows.isEmpty) return pw.SizedBox(height: 2);
    final widths = <int, pw.TableColumnWidth>{
      for (var index = 0; index < headers.length; index++)
        index: const pw.FlexColumnWidth(1),
    };
    return pw.Table(
      columnWidths: widths,
      children: [
        _tableRow(headers, header: true),
        for (final row in rows) _tableRow(row),
      ],
    );
  }

  pw.TableRow _tableRow(
    List<String> values, {
    bool header = false,
  }) => pw.TableRow(
    decoration: header
        ? const pw.BoxDecoration(color: _headerFill)
        : const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _rule, width: 0.35)),
          ),
    children: [
      for (final value in values)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          child: pw.Text(
            value,
            maxLines: header ? 1 : 2,
            style: pw.TextStyle(
              fontSize: header ? 7.5 : 7,
              fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: header ? _muted : _ink,
            ),
          ),
        ),
    ],
  );

  String _formatAmount(
    int cents,
    AppCurrency currency,
    CustomCurrencyDetails? customCurrency,
  ) => currency == AppCurrency.custom && customCurrency != null
      ? customCurrency.format(cents)
      : currency.format(cents);

  String _displayPreferenceName(String key) => switch (key) {
    'currency_code' => 'Currency',
    'custom_currency' => 'Custom currency',
    'app_theme_mode' => 'Theme mode',
    'app_appearance_preferences' => 'Appearance and layout',
    'auto_capture_mode' => 'Auto-capture mode',
    'auto_capture_master_enabled' => 'Auto-capture enabled',
    'auto_capture_ignored_senders' => 'Ignored senders',
    'custom_font' => 'Custom font',
    'counterpartyRules' => 'Counterparty rules',
    _ => key,
  };

  String _displayPreferenceValue(String key, Object? value) {
    if (key == 'custom_font') return 'Font file included in restorable formats';
    if (value is Map || value is List) return value.toString();
    return value?.toString() ?? '';
  }
}
