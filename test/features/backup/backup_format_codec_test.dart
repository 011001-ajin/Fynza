import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/features/backup/data/models/backup_dto.dart';
import 'package:fynza/features/backup/data/services/backup_format_codec.dart';
import 'package:fynza/features/backup/data/services/backup_validator.dart';
import 'package:fynza/features/backup/domain/models/backup_export_format.dart';

void main() {
  test('round-trips every structured backup format', () {
    final envelope = BackupEnvelopeDto(
      formatVersion: 1,
      appVersion: '1.0.0',
      dbSchemaVersion: 5,
      createdAt: 1796150000000,
      data: BackupDataDto(
        categories: const [
          CategoryDto(
            id: 1,
            name: 'Food, Dining',
            icon: '🍜',
            color: 0xFF123456,
            isIncome: false,
          ),
        ],
        transactions: const [
          TransactionDto(
            id: 2,
            amount: 1250,
            type: 'expense',
            categoryId: 1,
            date: 1796150000000,
            note: '=SUM(A1:A2), "memo"\nsecond line',
            createdAt: 1796150000000,
          ),
        ],
        budgets: const [
          BudgetDto(
            id: 3,
            categoryId: 1,
            amountLimit: 5000,
            month: 12,
            year: 2026,
          ),
        ],
        preferences: const {
          'currency_code': 'INR',
          'app_appearance_preferences': {'budgetGridColumns': 3},
        },
        capturedTransactions: const [],
        counterpartyRules: const [
          CounterpartyRuleDto(
            id: 4,
            normalizedCounterparty: 'GROCERY STORE',
            categoryId: 1,
            updatedAt: 1796150000000,
          ),
        ],
      ),
    );
    final codec = BackupFormatCodec();
    final validator = BackupValidator();

    for (final format in BackupExportFormat.values.where(
      (format) => format.isRestorable,
    )) {
      final bytes = codec.encode(envelope, format);
      final restored = validator.validate(codec.decode(bytes));

      expect(
        restored.data.toJson(),
        envelope.data.toJson(),
        reason: format.name,
      );
      expect(restored.createdAt, envelope.createdAt, reason: format.name);
    }

    final archiveBytes = codec.encodeSelectedFormats({
      BackupExportFormat.fynza: codec.encode(
        envelope,
        BackupExportFormat.fynza,
      ),
      BackupExportFormat.json: codec.encode(envelope, BackupExportFormat.json),
      BackupExportFormat.pdf: Uint8List.fromList('%PDF-test'.codeUnits),
    });
    final archive = ZipDecoder().decodeBytes(archiveBytes);
    expect(archive.findFile('fynza_backup_fynza.expbak'), isNotNull);
    expect(archive.findFile('fynza_backup_json.json'), isNotNull);
    expect(archive.findFile('fynza_backup_pdf.pdf'), isNotNull);

    final restoredArchive = validator.validate(codec.decode(archiveBytes));
    expect(restoredArchive.data.toJson(), envelope.data.toJson());
  });
}
