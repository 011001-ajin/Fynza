import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/transaction_import/data/repositories/transaction_import_repository_impl.dart';
import 'package:fynza/shared/models/transaction_type.dart';

void main() {
  late AppDatabase database;
  late TransactionImportRepositoryImpl repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = TransactionImportRepositoryImpl(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'previews CSV rows and skips exact possible duplicates on import',
    () async {
      final table = await repository.parseFile(
        Uint8List.fromList(
          utf8.encode(
            'Date,Amount,Type,Category,Description\r\n'
            '2026-03-01,12.34,Expense,Food & Dining,"Lunch, team"\r\n'
            '2026-03-02,-5.00,Expense,Transport,Bus fare\r\n'
            '2026-03-03,invalid,Expense,Food & Dining,Bad amount\r\n',
          ),
        ),
        'transactions.csv',
      );
      final categories = await repository.getCategories();
      final food = categories.singleWhere(
        (category) => category.name == 'Food & Dining',
      );
      final transport = categories.singleWhere(
        (category) => category.name == 'Transport',
      );
      await database
          .into(database.transactions)
          .insert(
            TransactionsCompanion.insert(
              amount: 1234,
              type: TransactionType.expense,
              categoryId: food.id,
              date: DateTime(2026, 3, 1),
              note: const Value('Lunch, team'),
            ),
          );

      final columns = repository.suggestColumns(table.headers);
      final drafts = await repository.preview(
        table: table,
        columns: columns,
        categoryMappings: {
          repository.normalizeCategoryName('Food & Dining'): food.id,
          repository.normalizeCategoryName('Transport'): transport.id,
        },
        defaultCategoryId: null,
        categories: categories,
      );

      expect(drafts, hasLength(3));
      expect(drafts[0].isPossibleDuplicate, isTrue);
      expect(drafts[1].transaction?.type, TransactionType.expense);
      expect(drafts[1].transaction?.amountCents, 500);
      expect(drafts[2].transaction, isNull);
      expect(drafts[2].error, contains('amount'));

      final result = await repository.importTransactions(
        drafts,
        includePossibleDuplicates: false,
      );
      expect(result.importedCount, 1);
      expect(result.skippedDuplicateCount, 1);
      expect(await database.select(database.transactions).get(), hasLength(2));

      final includedDuplicates = await repository.importTransactions(
        drafts,
        includePossibleDuplicates: true,
      );
      expect(includedDuplicates.importedCount, 2);
      expect(includedDuplicates.skippedDuplicateCount, 0);
      expect(await database.select(database.transactions).get(), hasLength(4));
    },
  );

  test('reads semicolon CSV and decimal-comma amounts', () async {
    final table = await repository.parseFile(
      Uint8List.fromList(
        utf8.encode(
          'Date;Amount;Type;Category;Description\n'
          '2026-03-04;-5,25;Dr.;Transport;Train',
        ),
      ),
      'transactions.csv',
    );
    final categories = await repository.getCategories();
    final transport = categories.singleWhere(
      (category) => category.name == 'Transport',
    );
    final drafts = await repository.preview(
      table: table,
      columns: repository.suggestColumns(table.headers),
      categoryMappings: {
        repository.normalizeCategoryName('Transport'): transport.id,
      },
      defaultCategoryId: null,
      categories: categories,
    );

    expect(drafts.single.transaction?.amountCents, 525);
    expect(drafts.single.transaction?.type, TransactionType.expense);
  });

  test(
    'supports a user-selected type when the source has no type column',
    () async {
      final table = await repository.parseFile(
        Uint8List.fromList(
          utf8.encode(
            'Date,Amount,Category\n'
            '2026-03-06,12.34,Food & Dining',
          ),
        ),
        'expenses.csv',
      );
      final categories = await repository.getCategories();
      final food = categories.singleWhere(
        (category) => category.name == 'Food & Dining',
      );
      final drafts = await repository.preview(
        table: table,
        columns: repository.suggestColumns(table.headers),
        categoryMappings: {
          repository.normalizeCategoryName('Food & Dining'): food.id,
        },
        defaultCategoryId: null,
        categories: categories,
        defaultType: TransactionType.expense,
      );

      expect(drafts.single.transaction?.type, TransactionType.expense);
      expect(drafts.single.transaction?.amountCents, 1234);
    },
  );

  test('reads the first data worksheet from an Excel workbook', () async {
    final workbook = Excel.createExcel();
    workbook['Transactions'].appendRow(
      ['Date', 'Amount', 'Type', 'Category'].map(TextCellValue.new).toList(),
    );
    workbook['Transactions'].appendRow(
      [
        '2026-03-05',
        '8.50',
        'Income',
        'Salary',
      ].map(TextCellValue.new).toList(),
    );
    final bytes = workbook.encode();

    final table = await repository.parseFile(
      Uint8List.fromList(bytes!),
      'transactions.xlsx',
    );

    expect(table.headers, ['Date', 'Amount', 'Type', 'Category']);
    expect(table.rows.single, ['2026-03-05', '8.50', 'Income', 'Salary']);
  });

  test('builds an Excel template with personal categories and dropdowns', () async {
    final categories = await repository.getCategories();
    final bytes = repository.buildExcelTemplate(categories);
    final workbook = Excel.decodeBytes(bytes);
    final transactions = workbook.tables['Transactions']!;
    final categorySheet = workbook.tables['Categories']!;

    expect(workbook.tables.keys, containsAll(['Transactions', 'Categories', 'Instructions']));
    expect(
      transactions.rows.first
          .map((cell) => (cell?.value as TextCellValue).value.text)
          .toList(),
      ['Date', 'Amount', 'Type', 'Category', 'Note'],
    );
    expect(categorySheet.rows.length, categories.length + 1);
    expect(
      transactions.getDataValidation(
        CellIndex.indexByString('C2'),
        end: CellIndex.indexByString('C501'),
      )?.type,
      DataValidationType.list,
    );
    expect(
      transactions.getDataValidation(
        CellIndex.indexByString('D2'),
        end: CellIndex.indexByString('D501'),
      )?.type,
      DataValidationType.list,
    );
  });

  test('builds a CSV template with the import headers only', () {
    expect(
      utf8.decode(repository.buildCsvTemplate()),
      'Date,Amount,Type,Category,Note\r\n',
    );
  });
}
