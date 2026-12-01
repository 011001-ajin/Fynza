import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel_plus/excel_plus.dart';

import '../../domain/models/backup_export_format.dart';
import '../../domain/models/backup_failure.dart';
import '../models/backup_dto.dart';
import 'backup_serializer.dart';

class BackupFormatCodec {
  static const _selectedFormatsManifest = 'fynza_backup_manifest.json';
  static const _selectedFormatsArchiveType = 'fynza_selected_backups';

  static const _recordFields = <String, List<String>>{
    'categories': ['id', 'name', 'icon', 'color', 'isIncome'],
    'transactions': [
      'id',
      'amount',
      'type',
      'categoryId',
      'date',
      'note',
      'createdAt',
    ],
    'budgets': ['id', 'categoryId', 'amountLimit', 'month', 'year'],
    'capturedTransactions': [
      'id',
      'amountCents',
      'type',
      'counterparty',
      'accountLast4',
      'reference',
      'occurredAt',
      'capturedAt',
      'sourcePackage',
      'sender',
      'dedupeKey',
      'status',
      'duplicateCount',
      'transactionId',
      'suggestedCategoryId',
    ],
    'counterpartyRules': [
      'id',
      'normalizedCounterparty',
      'categoryId',
      'updatedAt',
    ],
  };

  final BackupSerializer _nativeSerializer;

  BackupFormatCodec({BackupSerializer? nativeSerializer})
    : _nativeSerializer = nativeSerializer ?? BackupSerializer();

  Uint8List encode(BackupEnvelopeDto envelope, BackupExportFormat format) {
    if (!format.isRestorable) {
      throw ArgumentError.value(format, 'format', 'Format is read-only.');
    }

    return switch (format) {
      BackupExportFormat.fynza => _nativeSerializer.encode(envelope),
      BackupExportFormat.json => Uint8List.fromList(
        utf8.encode(jsonEncode(envelope.toJson())),
      ),
      BackupExportFormat.csv => _encodeCsvBundle(envelope),
      BackupExportFormat.excel => _encodeExcel(envelope),
      BackupExportFormat.pdf => throw ArgumentError.value(
        format,
        'format',
        'PDF is not a restorable format.',
      ),
    };
  }

  Map<String, dynamic> decode(Uint8List bytes) {
    return _decode(bytes, archiveDepth: 0);
  }

  Uint8List encodeSelectedFormats(Map<BackupExportFormat, Uint8List> files) {
    if (files.isEmpty) {
      throw ArgumentError.value(files, 'files', 'Select at least one format.');
    }

    final archive = Archive();
    final entries = <Map<String, String>>[];
    for (final format in BackupExportFormat.values) {
      final bytes = files[format];
      if (bytes == null) continue;

      final name = 'fynza_backup_${format.name}.${format.extension}';
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
      entries.add({'format': format.name, 'name': name});
    }
    archive.addFile(
      ArchiveFile.string(
        _selectedFormatsManifest,
        jsonEncode({
          'type': _selectedFormatsArchiveType,
          'version': 1,
          'files': entries,
        }),
      ),
    );

    final bytes = ZipEncoder().encode(archive);
    return Uint8List.fromList(bytes);
  }

  Map<String, dynamic> _decode(Uint8List bytes, {required int archiveDepth}) {
    if (bytes.length >= 2 &&
        bytes[0] == BackupSerializer.gzipMagicBytes[0] &&
        bytes[1] == BackupSerializer.gzipMagicBytes[1]) {
      return _nativeSerializer.decode(bytes);
    }

    if (_startsWith(bytes, [0x50, 0x4B, 0x03, 0x04])) {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        final selectedFormatsManifest = archive.findFile(
          _selectedFormatsManifest,
        );
        if (selectedFormatsManifest != null) {
          if (archiveDepth >= 3) {
            throw const InvalidFileFailure(
              'The backup archive is nested too deeply.',
            );
          }
          final innerBytes = _decodeSelectedFormatsArchive(
            archive,
            selectedFormatsManifest,
          );
          return _decode(innerBytes, archiveDepth: archiveDepth + 1);
        }
        if (archive.findFile('xl/workbook.xml') != null) {
          return _decodeExcel(bytes);
        }
        return _decodeCsvBundle(archive);
      } on BackupFailure {
        rethrow;
      } catch (error) {
        throw InvalidFileFailure('The ZIP backup could not be read: $error');
      }
    }

    if (_startsWith(bytes, [0x25, 0x50, 0x44, 0x46])) {
      throw const InvalidFileFailure(
        'PDF exports are read-only and cannot be restored.',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {
      throw const InvalidFileFailure(
        'The selected file is not a supported Fynza backup.',
      );
    }

    throw const InvalidFileFailure(
      'The selected file is not a supported Fynza backup.',
    );
  }

  Uint8List _decodeSelectedFormatsArchive(
    Archive archive,
    ArchiveFile manifestFile,
  ) {
    final manifest = _decodeJsonMap(manifestFile.readBytes()!);
    final entries = manifest['files'];
    if (manifest['type'] != _selectedFormatsArchiveType ||
        manifest['version'] != 1 ||
        entries is! List) {
      throw const InvalidFileFailure(
        'The selected ZIP does not contain a valid Fynza backup archive.',
      );
    }

    final files = <(BackupExportFormat, Uint8List)>[];
    for (final entry in entries) {
      if (entry is! Map ||
          entry['format'] is! String ||
          entry['name'] is! String) {
        throw const InvalidFileFailure(
          'The Fynza backup archive manifest is invalid.',
        );
      }

      final formatName = entry['format'] as String;
      final fileName = entry['name'] as String;
      BackupExportFormat? format;
      for (final candidate in BackupExportFormat.values) {
        if (candidate.name == formatName) {
          format = candidate;
          break;
        }
      }
      if (format == null ||
          fileName.isEmpty ||
          fileName.contains('/') ||
          fileName.contains(r'\')) {
        throw const InvalidFileFailure(
          'The Fynza backup archive manifest contains an invalid entry.',
        );
      }

      final file = archive.findFile(fileName);
      if (file == null) {
        throw const InvalidFileFailure(
          'A file listed in the Fynza backup archive is missing.',
        );
      }
      if (format.isRestorable) {
        files.add((format, Uint8List.fromList(file.readBytes()!)));
      }
    }

    if (files.isEmpty) {
      throw const InvalidFileFailure(
        'This ZIP contains only read-only exports and cannot be restored.',
      );
    }
    return files.first.$2;
  }

  Uint8List _encodeCsvBundle(BackupEnvelopeDto envelope) {
    final data = envelope.data.toJson();
    final archive = Archive();
    final manifest = {
      'formatVersion': envelope.formatVersion,
      'appVersion': envelope.appVersion,
      'dbSchemaVersion': envelope.dbSchemaVersion,
      'createdAt': envelope.createdAt,
    };
    archive.addFile(ArchiveFile.string('manifest.json', jsonEncode(manifest)));

    for (final section in _recordFields.keys) {
      final records = data[section] as List<dynamic>? ?? const [];
      final rows = <List<String>>[
        _recordFields[section]!,
        for (final record in records)
          _recordFields[section]!
              .map(
                (field) => _cellText((record as Map<String, dynamic>)[field]),
              )
              .toList(),
      ];
      archive.addFile(ArchiveFile.string('$section.csv', _encodeCsv(rows)));
    }

    final preferences = data['preferences'] as Map<String, dynamic>;
    final settingsRows = <List<String>>[
      ['key', 'value'],
      for (final entry in preferences.entries)
        [entry.key, jsonEncode(entry.value)],
    ];
    archive.addFile(
      ArchiveFile.string('settings.csv', _encodeCsv(settingsRows)),
    );

    final bytes = ZipEncoder().encode(archive);
    return Uint8List.fromList(bytes);
  }

  Map<String, dynamic> _decodeCsvBundle(Archive archive) {
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) {
      throw const InvalidFileFailure(
        'The ZIP file is missing its Fynza backup manifest.',
      );
    }
    final manifest = _decodeJsonMap(manifestFile.readBytes()!);
    final data = <String, dynamic>{
      'categories': _readCsvSection(archive, 'categories'),
      'transactions': _readCsvSection(archive, 'transactions'),
      'budgets': _readCsvSection(archive, 'budgets'),
      'capturedTransactions': _readCsvSection(archive, 'capturedTransactions'),
      'counterpartyRules': _readCsvSection(archive, 'counterpartyRules'),
      'preferences': _readCsvPreferences(archive),
    };
    return {...manifest, 'data': data};
  }

  List<Map<String, dynamic>> _readCsvSection(Archive archive, String section) {
    final file = archive.findFile('$section.csv');
    if (file == null) return const [];
    final rows = _parseCsv(utf8.decode(file.readBytes()!));
    if (rows.isEmpty) return const [];
    final headers = rows.first;
    return rows.skip(1).where(_hasCellValue).map((row) {
      final values = <String, String>{
        for (var index = 0; index < headers.length; index++)
          headers[index]: index < row.length ? _unescapeCell(row[index]) : '',
      };
      return _typedRecord(section, values);
    }).toList();
  }

  Map<String, dynamic> _readCsvPreferences(Archive archive) {
    final file = archive.findFile('settings.csv');
    if (file == null) return const {};
    final rows = _parseCsv(utf8.decode(file.readBytes()!));
    final preferences = <String, dynamic>{};
    for (final row in rows.skip(1)) {
      if (row.length < 2 || row.first.isEmpty) continue;
      try {
        preferences[row.first] = jsonDecode(_unescapeCell(row[1]));
      } on FormatException catch (error) {
        throw CorruptDataFailure(
          'Invalid setting value for ${row.first}: $error',
        );
      }
    }
    return preferences;
  }

  Uint8List _encodeExcel(BackupEnvelopeDto envelope) {
    final workbook = Excel.createExcel();
    final data = envelope.data.toJson();
    final metadata = {
      'formatVersion': envelope.formatVersion,
      'appVersion': envelope.appVersion,
      'dbSchemaVersion': envelope.dbSchemaVersion,
      'createdAt': envelope.createdAt,
    };
    _writeExcelRows(
      workbook['manifest'],
      ['key', 'value'],
      [
        for (final entry in metadata.entries)
          [entry.key, jsonEncode(entry.value)],
      ],
    );

    for (final section in _recordFields.keys) {
      final records = data[section] as List<dynamic>? ?? const [];
      _writeExcelRows(workbook[section], _recordFields[section]!, [
        for (final record in records)
          _recordFields[section]!
              .map(
                (field) => _cellText((record as Map<String, dynamic>)[field]),
              )
              .toList(),
      ]);
    }

    final preferences = data['preferences'] as Map<String, dynamic>;
    _writeExcelRows(
      workbook['settings'],
      ['key', 'value'],
      [
        for (final entry in preferences.entries)
          [entry.key, jsonEncode(entry.value)],
      ],
    );

    final bytes = workbook.encode();
    if (bytes == null) {
      throw const StorageErrorFailure('Could not encode the Excel backup.');
    }
    return Uint8List.fromList(bytes);
  }

  void _writeExcelRows(
    Sheet sheet,
    List<String> headers,
    List<List<String>> rows,
  ) {
    sheet.appendRow(headers.map(TextCellValue.new).toList());
    for (final row in rows) {
      sheet.appendRow(row.map(TextCellValue.new).toList());
    }
  }

  Map<String, dynamic> _decodeExcel(Uint8List bytes) {
    try {
      final workbook = Excel.decodeBytes(bytes);
      final manifestRows = _excelRows(workbook.tables['manifest']);
      final manifest = <String, dynamic>{};
      for (final row in manifestRows.skip(1)) {
        if (row.length < 2 || row.first.isEmpty) continue;
        manifest[row.first] = jsonDecode(row[1]);
      }
      final data = <String, dynamic>{
        for (final section in _recordFields.keys)
          section: _excelSection(workbook.tables[section], section),
        'preferences': _excelPreferences(
          _excelRows(workbook.tables['settings']),
        ),
      };
      return {...manifest, 'data': data};
    } on BackupFailure {
      rethrow;
    } catch (error) {
      throw InvalidFileFailure('The Excel backup could not be read: $error');
    }
  }

  List<List<String>> _excelRows(Sheet? sheet) {
    if (sheet == null || sheet.rows.isEmpty) return const [];
    return sheet.rows
        .map(
          (row) => row
              .map((cell) => _excelCellText(cell?.value))
              .toList(growable: false),
        )
        .toList(growable: false);
  }

  List<Map<String, dynamic>> _excelSection(Sheet? sheet, String section) {
    final rows = _excelRows(sheet);
    if (rows.isEmpty) return const [];
    final headers = rows.first;
    return rows.skip(1).where(_hasCellValue).map((row) {
      final values = <String, String>{
        for (var index = 0; index < headers.length; index++)
          headers[index]: index < row.length ? row[index] : '',
      };
      return _typedRecord(section, values);
    }).toList();
  }

  Map<String, dynamic> _excelPreferences(List<List<String>> rows) {
    final preferences = <String, dynamic>{};
    for (final row in rows.skip(1)) {
      if (row.length < 2 || row.first.isEmpty) continue;
      preferences[row.first] = jsonDecode(row[1]);
    }
    return preferences;
  }

  Map<String, dynamic> _typedRecord(
    String section,
    Map<String, String> values,
  ) {
    const integerFields = {
      'id',
      'amount',
      'amountCents',
      'categoryId',
      'color',
      'date',
      'createdAt',
      'amountLimit',
      'month',
      'year',
      'occurredAt',
      'capturedAt',
      'duplicateCount',
      'transactionId',
      'suggestedCategoryId',
      'updatedAt',
    };
    const booleanFields = {'isIncome'};
    return {
      for (final field in _recordFields[section]!)
        field: _parseField(
          field,
          values[field] ?? '',
          integerFields,
          booleanFields,
        ),
    };
  }

  dynamic _parseField(
    String field,
    String value,
    Set<String> integerFields,
    Set<String> booleanFields,
  ) {
    if (value.isEmpty &&
        (field == 'note' ||
            field == 'counterparty' ||
            field == 'accountLast4' ||
            field == 'reference' ||
            field == 'duplicateCount' ||
            field == 'transactionId' ||
            field == 'suggestedCategoryId')) {
      return null;
    }
    if (integerFields.contains(field)) {
      return int.tryParse(value) ?? value;
    }
    if (booleanFields.contains(field)) {
      if (value == 'true') return true;
      if (value == 'false') return false;
    }
    return value;
  }

  String _cellText(Object? value) => value == null
      ? ''
      : value is String
      ? value
      : value is bool
      ? value.toString()
      : value.toString();

  String _excelCellText(CellValue? value) => switch (value) {
    null => '',
    TextCellValue() => value.value.text ?? '',
    IntCellValue() => value.value.toString(),
    DoubleCellValue() => value.value.toString(),
    BoolCellValue() => value.value.toString(),
    DateCellValue() => value.asDateTimeLocal().toIso8601String(),
    TimeCellValue() => value.toString(),
    DateTimeCellValue() => value.asDateTimeLocal().toIso8601String(),
    _ => throw const CorruptDataFailure(
      'The Excel backup contains an unsupported cell type.',
    ),
  };

  String _encodeCsv(List<List<String>> rows) =>
      rows.map((row) => row.map(_escapeCsvCell).join(',')).join('\r\n');

  String _escapeCsvCell(String value) {
    final safeValue =
        value.isNotEmpty && RegExp(r'^[=+\-@\t\r]').hasMatch(value)
        ? "'$value"
        : value;
    if (safeValue.contains(',') ||
        safeValue.contains('"') ||
        safeValue.contains('\r') ||
        safeValue.contains('\n')) {
      return '"${safeValue.replaceAll('"', '""')}"';
    }
    return safeValue;
  }

  String _unescapeCell(String value) {
    if (value.length > 1 &&
        value.startsWith("'") &&
        RegExp(r'^[=+\-@\t\r]').hasMatch(value.substring(1))) {
      return value.substring(1);
    }
    return value;
  }

  List<List<String>> _parseCsv(String source) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    for (var index = 0; index < source.length; index++) {
      final character = source[index];
      if (quoted) {
        if (character == '"') {
          if (index + 1 < source.length && source[index + 1] == '"') {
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
      } else if (character == ',') {
        row.add(cell.toString());
        cell.clear();
      } else if (character == '\n' || character == '\r') {
        row.add(cell.toString());
        cell.clear();
        if (row.any((value) => value.isNotEmpty)) rows.add(row);
        row = <String>[];
        if (character == '\r' &&
            index + 1 < source.length &&
            source[index + 1] == '\n') {
          index++;
        }
      } else {
        cell.write(character);
      }
    }
    if (quoted) {
      throw const CorruptDataFailure(
        'A CSV backup contains an unclosed quote.',
      );
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }

  bool _hasCellValue(List<String> row) => row.any((value) => value.isNotEmpty);

  Map<String, dynamic> _decodeJsonMap(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const InvalidFileFailure('The backup manifest is invalid.');
  }

  bool _startsWith(Uint8List bytes, List<int> prefix) =>
      bytes.length >= prefix.length &&
      List.generate(
        prefix.length,
        (index) => bytes[index],
      ).asMap().entries.every((entry) => entry.value == prefix[entry.key]);
}
