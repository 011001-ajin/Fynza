import 'dart:typed_data';

import '../../../../shared/models/transaction_type.dart';
import '../models/transaction_import.dart';

abstract interface class TransactionImportRepository {
  Future<SpreadsheetImportTable> parseFile(Uint8List bytes, String fileName);

  Future<List<ImportCategory>> getCategories();

  Uint8List buildExcelTemplate(List<ImportCategory> categories);

  Uint8List buildCsvTemplate();

  Map<ImportColumn, int?> suggestColumns(List<String> headers);

  Set<String> getSourceCategories(SpreadsheetImportTable table, int? column);

  String normalizeCategoryName(String name);

  Future<List<TransactionImportDraft>> preview({
    required SpreadsheetImportTable table,
    required Map<ImportColumn, int?> columns,
    required Map<String, int> categoryMappings,
    required int? defaultCategoryId,
    required List<ImportCategory> categories,
    TransactionType? defaultType,
  });

  Future<TransactionImportResult> importTransactions(
    Iterable<TransactionImportDraft> drafts, {
    required bool includePossibleDuplicates,
  });
}
