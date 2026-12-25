import 'dart:convert';
import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart';

import '../../domain/models/transaction_import.dart';

class TransactionImportTemplateGenerator {
  const TransactionImportTemplateGenerator();

  Uint8List buildCsvTemplate() => Uint8List.fromList(
    utf8.encode('Date,Amount,Type,Category,Note\r\n'),
  );

  Uint8List buildExcelTemplate(List<ImportCategory> categories) {
    final workbook = Excel.createExcel();
    final defaultSheet = workbook.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Transactions') {
      workbook.rename(defaultSheet, 'Transactions');
    }
    workbook.setDefaultSheet('Transactions');

    final transactions = workbook['Transactions'];
    transactions.appendRow(
      ['Date', 'Amount', 'Type', 'Category', 'Note']
          .map(TextCellValue.new)
          .toList(),
    );
    for (var column = 0; column < 5; column++) {
      transactions.setColumnWidth(column, [16.0, 16.0, 14.0, 24.0, 32.0][column]);
    }
    transactions.setDataValidation(
      CellIndex.indexByString('C2'),
      DataValidation.list(
        const ['Expense', 'Income'],
        prompt: 'Choose whether this is an expense or income.',
        error: 'Choose Expense or Income from the dropdown.',
      ),
      end: CellIndex.indexByString('C501'),
    );

    final categoriesSheet = workbook['Categories'];
    categoriesSheet.appendRow([TextCellValue('Category')]);
    final sortedCategories = [...categories]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    for (final category in sortedCategories) {
      categoriesSheet.appendRow([TextCellValue(category.name)]);
    }
    categoriesSheet.setColumnWidth(0, 30.0);
    if (sortedCategories.isNotEmpty) {
      transactions.setDataValidation(
        CellIndex.indexByString('D2'),
        DataValidation.listFromRange(
          "Categories!\$A\$2:\$A\$${sortedCategories.length + 1}",
          prompt: 'Choose a category from your Fynza categories.',
          error: 'Choose a category from the Categories sheet.',
        ),
        end: CellIndex.indexByString('D501'),
      );
    }

    final instructions = workbook['Instructions'];
    for (final row in const [
      ['Fynza transaction import template'],
      ['Add one transaction per row on the Transactions sheet.'],
      ['Date: use YYYY-MM-DD, for example 2026-12-24.'],
      ['Amount: enter a positive amount in your current Fynza currency.'],
      ['Type: select Expense or Income from the dropdown.'],
      ['Category: select one of your existing Fynza categories.'],
      ['Note: optional description. Leave blank if not needed.'],
      ['When exporting CSV, export the Transactions sheet only.'],
    ]) {
      instructions.appendRow(row.map(TextCellValue.new).toList());
    }
    instructions.setColumnWidth(0, 88.0);

    final bytes = workbook.encode();
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Could not create the Excel template.');
    }
    return Uint8List.fromList(bytes);
  }
}
