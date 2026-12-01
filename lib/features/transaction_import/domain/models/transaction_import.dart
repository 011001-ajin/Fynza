import '../../../../shared/models/transaction_type.dart';

enum ImportColumn { date, amount, type, category, note }

extension ImportColumnLabel on ImportColumn {
  String get label => switch (this) {
    ImportColumn.date => 'Date',
    ImportColumn.amount => 'Amount',
    ImportColumn.type => 'Type',
    ImportColumn.category => 'Category',
    ImportColumn.note => 'Note / description',
  };
}

class SpreadsheetImportTable {
  final List<String> headers;
  final List<List<String>> rows;
  final List<int> sourceLineNumbers;

  const SpreadsheetImportTable({
    required this.headers,
    required this.rows,
    required this.sourceLineNumbers,
  });
}

class ImportCategory {
  final int id;
  final String name;
  final bool isIncome;

  const ImportCategory({
    required this.id,
    required this.name,
    required this.isIncome,
  });
}

class ImportedTransaction {
  final DateTime date;
  final int amountCents;
  final TransactionType type;
  final int categoryId;
  final String? note;

  const ImportedTransaction({
    required this.date,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.note,
  });
}

class TransactionImportDraft {
  final int sourceLine;
  final ImportedTransaction? transaction;
  final String? error;
  final bool isPossibleDuplicate;

  const TransactionImportDraft({
    required this.sourceLine,
    required this.transaction,
    required this.error,
    required this.isPossibleDuplicate,
  });
}

class TransactionImportResult {
  final int importedCount;
  final int skippedDuplicateCount;

  const TransactionImportResult({
    required this.importedCount,
    required this.skippedDuplicateCount,
  });
}
