import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:intl/intl.dart';

import '../../../../data/db/app_database.dart';
import '../../../../shared/models/transaction_type.dart';
import '../../domain/models/transaction_import.dart';
import '../../domain/repositories/transaction_import_repository.dart';
import '../services/transaction_import_template_generator.dart';

class TransactionImportRepositoryImpl implements TransactionImportRepository {
  final AppDatabase _database;

  const TransactionImportRepositoryImpl(this._database);

  static const _templateGenerator = TransactionImportTemplateGenerator();

  @override
  Uint8List buildExcelTemplate(List<ImportCategory> categories) =>
      _templateGenerator.buildExcelTemplate(categories);

  @override
  Uint8List buildCsvTemplate() => _templateGenerator.buildCsvTemplate();

  @override
  Future<SpreadsheetImportTable> parseFile(
    Uint8List bytes,
    String fileName,
  ) async {
    if (bytes.isEmpty) {
      throw const FormatException('The selected file is empty.');
    }

    final extension = fileName.split('.').last.toLowerCase();
    final rows = switch (extension) {
      'csv' => _parseCsv(utf8.decode(bytes, allowMalformed: false)),
      'xlsx' => _parseWorkbook(bytes),
      _ => throw const FormatException(
        'Choose a CSV file or an Excel workbook (.xlsx).',
      ),
    };
    if (rows.length < 2 || rows.first.every((cell) => cell.trim().isEmpty)) {
      throw const FormatException(
        'The file needs a header row and at least one transaction row.',
      );
    }

    final headers = rows.first
        .asMap()
        .entries
        .map(
          (entry) => entry.value.trim().isEmpty
              ? 'Column ${entry.key + 1}'
              : entry.value.trim(),
        )
        .toList(growable: false);
    final dataRows = <List<String>>[];
    final lineNumbers = <int>[];
    for (var index = 1; index < rows.length; index++) {
      final row = rows[index];
      if (row.every((cell) => cell.trim().isEmpty)) continue;
      dataRows.add(row);
      lineNumbers.add(index + 1);
    }
    if (dataRows.isEmpty) {
      throw const FormatException('The file contains no transaction rows.');
    }

    return SpreadsheetImportTable(
      headers: headers,
      rows: dataRows,
      sourceLineNumbers: lineNumbers,
    );
  }

  @override
  Future<List<ImportCategory>> getCategories() async {
    final categories = await _database.select(_database.categories).get();
    return categories
        .map(
          (category) => ImportCategory(
            id: category.id,
            name: category.name,
            isIncome: category.isIncome,
          ),
        )
        .toList(growable: false);
  }

  @override
  Map<ImportColumn, int?> suggestColumns(List<String> headers) {
    final normalizedHeaders = headers.map(_normalizeHeader).toList();
    final aliases = <ImportColumn, Set<String>>{
      ImportColumn.date: {
        'date',
        'transaction date',
        'posted date',
        'value date',
        'txn date',
      },
      ImportColumn.amount: {'amount', 'amount inr', 'total', 'value'},
      ImportColumn.type: {
        'type',
        'transaction type',
        'debit credit',
        'dr cr',
        'kind',
      },
      ImportColumn.category: {'category', 'category name', 'group'},
      ImportColumn.note: {
        'note',
        'description',
        'details',
        'narration',
        'merchant',
        'memo',
        'payee',
      },
    };
    final columns = <ImportColumn, int?>{};
    for (final column in ImportColumn.values) {
      final index = normalizedHeaders.indexWhere(
        (header) => aliases[column]!.contains(header),
      );
      columns[column] = index < 0 ? null : index;
    }
    return columns;
  }

  @override
  Set<String> getSourceCategories(SpreadsheetImportTable table, int? column) {
    if (column == null) return const {};
    return {
      for (final row in table.rows)
        if (column < row.length && row[column].trim().isNotEmpty)
          row[column].trim(),
    };
  }

  @override
  String normalizeCategoryName(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  @override
  Future<List<TransactionImportDraft>> preview({
    required SpreadsheetImportTable table,
    required Map<ImportColumn, int?> columns,
    required Map<String, int> categoryMappings,
    required int? defaultCategoryId,
    required List<ImportCategory> categories,
    TransactionType? defaultType,
  }) async {
    final dateColumn = columns[ImportColumn.date];
    final amountColumn = columns[ImportColumn.amount];
    final categoryById = {
      for (final category in categories) category.id: category,
    };
    final existing = await _database.select(_database.transactions).get();
    final seenKeys = {
      for (final transaction in existing)
        _duplicateKey(
          date: transaction.date,
          amountCents: transaction.amount,
          type: transaction.type,
          categoryId: transaction.categoryId,
          note: transaction.note,
        ),
    };

    return [
      for (var index = 0; index < table.rows.length; index++)
        _buildDraft(
          row: table.rows[index],
          sourceLine: table.sourceLineNumbers[index],
          dateColumn: dateColumn,
          amountColumn: amountColumn,
          typeColumn: columns[ImportColumn.type],
          categoryColumn: columns[ImportColumn.category],
          noteColumn: columns[ImportColumn.note],
          categoryMappings: categoryMappings,
          defaultCategoryId: defaultCategoryId,
          defaultType: defaultType,
          categoryById: categoryById,
          seenKeys: seenKeys,
        ),
    ];
  }

  @override
  Future<TransactionImportResult> importTransactions(
    Iterable<TransactionImportDraft> drafts, {
    required bool includePossibleDuplicates,
  }) async {
    return _database.transaction(() async {
      final existing = await _database.select(_database.transactions).get();
      final knownKeys = {
        for (final transaction in existing)
          _duplicateKey(
            date: transaction.date,
            amountCents: transaction.amount,
            type: transaction.type,
            categoryId: transaction.categoryId,
            note: transaction.note,
          ),
      };
      final rowsToInsert = <TransactionsCompanion>[];
      var skippedDuplicates = 0;

      for (final draft in drafts) {
        final transaction = draft.transaction;
        if (transaction == null) continue;

        final key = _duplicateKey(
          date: transaction.date,
          amountCents: transaction.amountCents,
          type: transaction.type,
          categoryId: transaction.categoryId,
          note: transaction.note,
        );
        if (!includePossibleDuplicates && !knownKeys.add(key)) {
          skippedDuplicates++;
          continue;
        }
        knownKeys.add(key);
        rowsToInsert.add(
          TransactionsCompanion.insert(
            amount: transaction.amountCents,
            type: transaction.type,
            categoryId: transaction.categoryId,
            date: transaction.date,
            note: Value(transaction.note),
          ),
        );
      }

      if (rowsToInsert.isNotEmpty) {
        await _database.batch((batch) {
          batch.insertAll(_database.transactions, rowsToInsert);
        });
      }
      return TransactionImportResult(
        importedCount: rowsToInsert.length,
        skippedDuplicateCount: skippedDuplicates,
      );
    });
  }

  TransactionImportDraft _buildDraft({
    required List<String> row,
    required int sourceLine,
    required int? dateColumn,
    required int? amountColumn,
    required int? typeColumn,
    required int? categoryColumn,
    required int? noteColumn,
    required Map<String, int> categoryMappings,
    required int? defaultCategoryId,
    required TransactionType? defaultType,
    required Map<int, ImportCategory> categoryById,
    required Set<String> seenKeys,
  }) {
    try {
      if (dateColumn == null || amountColumn == null) {
        throw const FormatException(
          'Map both a date column and an amount column to continue.',
        );
      }
      final date = _parseDate(_cell(row, dateColumn));
      final signedAmountCents = _parseAmountCents(_cell(row, amountColumn));
      final amountCents = signedAmountCents.abs();
      final type = typeColumn == null
          ? defaultType ?? _inferType(signedAmountCents)
          : _parseType(_cell(row, typeColumn));

      final sourceCategory = categoryColumn == null
          ? ''
          : _cell(row, categoryColumn).trim();
      final categoryId = sourceCategory.isEmpty
          ? defaultCategoryId
          : categoryMappings[normalizeCategoryName(sourceCategory)];
      if (categoryId == null) {
        throw FormatException(
          sourceCategory.isEmpty
              ? 'Choose a default Fynza category.'
              : 'Map "$sourceCategory" to a Fynza category.',
        );
      }
      final category = categoryById[categoryId];
      if (category == null || category.isIncome != type.isIncome) {
        throw const FormatException(
          'The selected category does not match the transaction type.',
        );
      }

      final noteValue = noteColumn == null ? '' : _cell(row, noteColumn).trim();
      final transaction = ImportedTransaction(
        date: date,
        amountCents: amountCents,
        type: type,
        categoryId: categoryId,
        note: noteValue.isEmpty ? null : noteValue,
      );
      final duplicateKey = _duplicateKey(
        date: date,
        amountCents: amountCents,
        type: type,
        categoryId: categoryId,
        note: transaction.note,
      );
      final isPossibleDuplicate = !seenKeys.add(duplicateKey);
      return TransactionImportDraft(
        sourceLine: sourceLine,
        transaction: transaction,
        error: null,
        isPossibleDuplicate: isPossibleDuplicate,
      );
    } on FormatException catch (error) {
      return TransactionImportDraft(
        sourceLine: sourceLine,
        transaction: null,
        error: error.message,
        isPossibleDuplicate: false,
      );
    }
  }

  List<List<String>> _parseWorkbook(Uint8List bytes) {
    final workbook = Excel.decodeBytes(bytes);
    for (final sheet in workbook.tables.values) {
      final rows = sheet.rows
          .map(
            (row) => row
                .map((cell) => _cellText(cell?.value))
                .toList(growable: false),
          )
          .where((row) => row.any((cell) => cell.trim().isNotEmpty))
          .toList(growable: false);
      if (rows.isNotEmpty) return rows;
    }
    throw const FormatException('The Excel workbook has no data sheet.');
  }

  List<List<String>> _parseCsv(String source) {
    final normalized = source.startsWith('\uFEFF')
        ? source.substring(1)
        : source;
    final delimiter = _detectDelimiter(normalized);
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;

    for (var index = 0; index < normalized.length; index++) {
      final character = normalized[index];
      if (quoted) {
        if (character == '"') {
          if (index + 1 < normalized.length && normalized[index + 1] == '"') {
            cell.write('"');
            index++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(character);
        }
      } else if (character == '"' && cell.isEmpty) {
        quoted = true;
      } else if (character == delimiter) {
        row.add(cell.toString());
        cell.clear();
      } else if (character == '\n' || character == '\r') {
        row.add(cell.toString());
        cell.clear();
        if (row.any((value) => value.isNotEmpty)) rows.add(row);
        row = <String>[];
        if (character == '\r' &&
            index + 1 < normalized.length &&
            normalized[index + 1] == '\n') {
          index++;
        }
      } else {
        cell.write(character);
      }
    }
    if (quoted) {
      throw const FormatException('A CSV field has an unclosed quote.');
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }

  String _detectDelimiter(String source) {
    final counts = <String, int>{',': 0, ';': 0, '\t': 0};
    var quoted = false;
    for (var index = 0; index < source.length; index++) {
      final character = source[index];
      if (character == '"') {
        if (quoted && index + 1 < source.length && source[index + 1] == '"') {
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted && (character == '\r' || character == '\n')) {
        break;
      } else if (!quoted && counts.containsKey(character)) {
        counts[character] = counts[character]! + 1;
      }
    }

    return counts.entries
        .reduce((current, next) => next.value > current.value ? next : current)
        .key;
  }

  String _cellText(CellValue? value) => switch (value) {
    null => '',
    TextCellValue() => value.value.text ?? '',
    IntCellValue() => value.value.toString(),
    DoubleCellValue() => value.value.toString(),
    BoolCellValue() => value.value.toString(),
    DateCellValue() => value.asDateTimeLocal().toIso8601String(),
    TimeCellValue() => value.toString(),
    DateTimeCellValue() => value.asDateTimeLocal().toIso8601String(),
    _ => value.toString(),
  };

  DateTime _parseDate(String value) {
    final input = value.trim();
    final isoDate = DateTime.tryParse(input);
    if (isoDate != null) return isoDate;

    for (final pattern in [
      'd/M/yyyy',
      'dd/MM/yyyy',
      'M/d/yyyy',
      'MM/dd/yyyy',
      'd-M-yyyy',
      'dd-MM-yyyy',
      'yyyy/M/d',
      'yyyy-MM-dd',
    ]) {
      try {
        return DateFormat(pattern).parseStrict(input);
      } on FormatException {
        continue;
      }
    }
    throw FormatException('Could not read date "$input". Use a standard date.');
  }

  int _parseAmountCents(String value) {
    var input = value.trim();
    if (input.isEmpty) throw const FormatException('Amount is empty.');

    final isParenthesizedNegative =
        input.startsWith('(') && input.endsWith(')');
    input = input.replaceAll(RegExp(r'[^\d,.\-+]'), '');
    if (input.isEmpty) {
      throw FormatException('Could not read amount "$value".');
    }
    final isNegative = isParenthesizedNegative || input.startsWith('-');
    final signOffset = input.startsWith('-') || input.startsWith('+') ? 1 : 0;
    if (input.substring(signOffset).contains(RegExp(r'[+\-]'))) {
      throw FormatException('Could not read amount "$value".');
    }
    input = input.replaceAll(RegExp(r'[+\-]'), '');

    final comma = input.lastIndexOf(',');
    final dot = input.lastIndexOf('.');
    if (comma >= 0 && dot >= 0) {
      if (comma > dot) {
        input = input.replaceAll('.', '').replaceAll(',', '.');
      } else {
        input = input.replaceAll(',', '');
      }
    } else if (comma >= 0) {
      final decimalDigits = input.length - comma - 1;
      input = decimalDigits == 1 || decimalDigits == 2
          ? input.replaceAll(',', '.')
          : input.replaceAll(',', '');
    }

    final parts = input.split('.');
    if (parts.length > 2 ||
        parts.any(
          (part) => part.isNotEmpty && !RegExp(r'^\d+$').hasMatch(part),
        )) {
      throw FormatException('Could not read amount "$value".');
    }
    final whole = int.tryParse(parts.first.isEmpty ? '0' : parts.first);
    if (whole == null) {
      throw FormatException('Could not read amount "$value".');
    }
    final fraction = parts.length == 1 ? '' : parts[1];
    final centsText = '${fraction}00'.substring(0, 2);
    var amountCents = whole * 100 + int.parse(centsText);
    if (fraction.length > 2 && int.parse(fraction[2]) >= 5) {
      amountCents++;
    }
    return isNegative ? -amountCents : amountCents;
  }

  TransactionType _parseType(String value) {
    final normalized = value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (const {
      'expense',
      'debit',
      'dr',
      'withdrawal',
      'payment',
      'purchase',
      'spend',
    }.contains(normalized)) {
      return TransactionType.expense;
    }
    if (const {
      'income',
      'credit',
      'cr',
      'deposit',
      'salary',
      'refund',
    }.contains(normalized)) {
      return TransactionType.income;
    }
    throw FormatException('Could not identify transaction type "$value".');
  }

  TransactionType _inferType(int amountCents) {
    if (amountCents < 0) return TransactionType.expense;
    if (amountCents > 0) return TransactionType.income;
    throw const FormatException(
      'Map a type column for rows with an amount of zero.',
    );
  }

  String _cell(List<String> row, int? column) {
    if (column == null || column < 0 || column >= row.length) return '';
    return row[column];
  }

  String _normalizeHeader(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  String _duplicateKey({
    required DateTime date,
    required int amountCents,
    required TransactionType type,
    required int categoryId,
    required String? note,
  }) {
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    return '$dateKey|$amountCents|${type.name}|$categoryId|'
        '${note?.trim().toLowerCase() ?? ''}';
  }
}
