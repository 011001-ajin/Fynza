import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/models/transaction_type.dart';
import '../../../../shared/widgets/fading_scroll_boundary.dart';
import '../../domain/models/transaction_import.dart';
import '../../domain/repositories/transaction_import_repository.dart';

class TransactionImportDialog extends StatefulWidget {
  final TransactionImportRepository repository;

  const TransactionImportDialog({super.key, required this.repository});

  @override
  State<TransactionImportDialog> createState() =>
      _TransactionImportDialogState();
}

class _TransactionImportDialogState extends State<TransactionImportDialog> {
  SpreadsheetImportTable? _table;
  List<ImportCategory> _categories = const [];
  Map<ImportColumn, int?> _columns = {
    for (final column in ImportColumn.values) column: null,
  };
  Map<String, int> _categoryMappings = {};
  List<TransactionImportDraft> _drafts = const [];
  int? _defaultCategoryId;
  TransactionType? _defaultType;
  String? _fileName;
  String? _error;
  String? _templateMessage;
  bool _isLoading = false;
  bool _isPreviewing = false;
  bool _isImporting = false;
  bool _includePossibleDuplicates = false;
  int _previewRequest = 0;

  int get _importableCount => _drafts.where((draft) {
    return draft.transaction != null &&
        (_includePossibleDuplicates || !draft.isPossibleDuplicate);
  }).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;

    return AlertDialog(
      title: const Text('Import transactions'),
      content: SizedBox(
        width: 580,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: screenHeight * 0.72),
          child: FadingScrollBoundary(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Import CSV or Excel (.xlsx) files exported from Google Sheets or LibreOffice. Amounts use your current Fynza currency; no currency conversion is performed.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                _templateInstructions(theme),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isLoading || _isImporting ? null : _pickFile,
                  icon: const Icon(Icons.file_open_outlined),
                  label: Text(_fileName ?? 'Choose CSV or XLSX file'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isLoading || _isImporting
                          ? null
                          : () => _downloadTemplate(asExcel: true),
                      icon: const Icon(Icons.table_view_outlined),
                      label: const Text('Excel template'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isLoading || _isImporting
                          ? null
                          : () => _downloadTemplate(asExcel: false),
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('CSV template'),
                    ),
                  ],
                ),
                if (_templateMessage case final message?) ...[
                  const SizedBox(height: 4),
                  Text(message, style: theme.textTheme.bodySmall),
                ],
                if (_isLoading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                if (_table case final table?) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Match the spreadsheet columns to transaction fields.',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (final column in ImportColumn.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _columnSelector(column, table.headers),
                    ),
                  if (_columns[ImportColumn.type] == null)
                    _typeFallbackSelector(),
                  if (_columns[ImportColumn.category] != null)
                    _categoryMappingsWidget(theme),
                  _defaultCategorySelector(
                    label: _columns[ImportColumn.category] == null
                        ? 'Category for all imported rows'
                        : 'Category for blank category cells',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _columns[ImportColumn.type] == null
                        ? 'Choose a default type or infer it from the amount sign.'
                        : 'Amounts are interpreted in your current Fynza currency and stored in its smallest unit. No currency conversion is performed.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Divider(height: 24),
                  _previewSection(theme),
                ],
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isImporting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed:
              _isImporting ||
                  _isLoading ||
                  _isPreviewing ||
                  _importableCount == 0
              ? null
              : _importRows,
          icon: _isImporting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_done_outlined),
          label: Text('Import $_importableCount'),
        ),
      ],
    );
  }

  Widget _templateInstructions(ThemeData theme) {
    const steps = [
      (
        'Download a template',
        'Choose Excel for category dropdowns, or CSV for a simple spreadsheet.',
      ),
      (
        'Fill in your transactions',
        'In Excel, use the Transactions sheet and keep its header row unchanged. Add one transaction per row.',
      ),
      (
        'Use the expected values',
        'Enter dates as YYYY-MM-DD, positive amounts in your current Fynza currency, Type as Expense or Income, and an existing category name. Note is optional.',
      ),
      (
        'Save and choose the file',
        'Save your spreadsheet, then tap Choose CSV or XLSX file. For Excel, import the workbook with its Transactions sheet first.',
      ),
      (
        'Review and import',
        'Match columns and categories, review invalid rows and possible duplicates, then tap Import. Correct mappings here or edit the source file and choose it again.',
      ),
    ];

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        leading: Icon(
          Icons.help_outline_rounded,
          color: theme.colorScheme.primary,
        ),
        title: const Text('How to use the template'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          for (var index = 0; index < steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    child: Text('${index + 1}', style: theme.textTheme.labelSmall),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[index].$1, style: theme.textTheme.labelLarge),
                        Text(
                          steps[index].$2,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _columnSelector(ImportColumn field, List<String> headers) {
    return DropdownButtonFormField<int>(
      initialValue: _columns[field] ?? -1,
      decoration: InputDecoration(
        labelText: field.label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        const DropdownMenuItem(value: -1, child: Text('Not mapped')),
        for (var index = 0; index < headers.length; index++)
          DropdownMenuItem(value: index, child: Text(headers[index])),
      ],
      onChanged: _isImporting
          ? null
          : (value) {
              if (value == null) return;
              setState(() {
                _columns[field] = value < 0 ? null : value;
                if (field == ImportColumn.category) {
                  _initializeCategoryMappings();
                }
              });
              _refreshPreview();
            },
    );
  }

  Widget _categoryMappingsWidget(ThemeData theme) {
    final table = _table!;
    final values = widget.repository.getSourceCategories(
      table,
      _columns[ImportColumn.category],
    );
    if (values.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Match source categories', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (final sourceName in values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DropdownButtonFormField<int>(
              initialValue:
                  _categoryMappings[widget.repository.normalizeCategoryName(
                    sourceName,
                  )] ??
                  -1,
              decoration: InputDecoration(
                labelText: sourceName,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: -1,
                  child: Text('Choose a Fynza category'),
                ),
                for (final category in _categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
              ],
              onChanged: _isImporting
                  ? null
                  : (value) {
                      if (value == null) return;
                      final key = widget.repository.normalizeCategoryName(
                        sourceName,
                      );
                      setState(() {
                        if (value < 0) {
                          _categoryMappings.remove(key);
                        } else {
                          _categoryMappings[key] = value;
                        }
                      });
                      _refreshPreview();
                    },
            ),
          ),
      ],
    );
  }

  Widget _defaultCategorySelector({required String label}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<int>(
        initialValue: _defaultCategoryId ?? -1,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(value: -1, child: Text('Choose a category')),
          for (final category in _categories)
            DropdownMenuItem(value: category.id, child: Text(category.name)),
        ],
        onChanged: _isImporting
            ? null
            : (value) {
                setState(
                  () => _defaultCategoryId = value == null || value < 0
                      ? null
                      : value,
                );
                _refreshPreview();
              },
      ),
    );
  }

  Widget _typeFallbackSelector() {
    final selectedValue = switch (_defaultType) {
      null => -1,
      TransactionType.expense => 0,
      TransactionType.income => 1,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<int>(
        initialValue: selectedValue,
        decoration: const InputDecoration(
          labelText: 'Type when the amount has no type column',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: const [
          DropdownMenuItem(value: -1, child: Text('Infer from amount sign')),
          DropdownMenuItem(value: 0, child: Text('All expenses')),
          DropdownMenuItem(value: 1, child: Text('All income')),
        ],
        onChanged: _isImporting
            ? null
            : (value) {
                setState(() {
                  _defaultType = switch (value) {
                    0 => TransactionType.expense,
                    1 => TransactionType.income,
                    _ => null,
                  };
                });
                _refreshPreview();
              },
      ),
    );
  }

  Widget _previewSection(ThemeData theme) {
    final validCount = _drafts
        .where((draft) => draft.transaction != null)
        .length;
    final invalidCount = _drafts.length - validCount;
    final duplicateCount = _drafts
        .where(
          (draft) => draft.transaction != null && draft.isPossibleDuplicate,
        )
        .length;
    final previewRows = _drafts.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Preview', style: theme.textTheme.titleSmall),
        if (_isPreviewing) const LinearProgressIndicator(),
        const SizedBox(height: 4),
        Text(
          '$validCount valid rows${invalidCount > 0 ? ', $invalidCount need correction' : ''}. $duplicateCount possible duplicates.',
          style: theme.textTheme.bodySmall,
        ),
        if (duplicateCount > 0)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: _includePossibleDuplicates,
            title: const Text('Include possible duplicates'),
            subtitle: const Text(
              'Duplicates match date, amount, type, category, and note.',
            ),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (value) {
              setState(() => _includePossibleDuplicates = value ?? false);
            },
          ),
        const SizedBox(height: 4),
        for (final draft in previewRows) _previewRow(draft, theme),
        if (_drafts.length > previewRows.length)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Showing ${previewRows.length} of ${_drafts.length} rows.',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _previewRow(TransactionImportDraft draft, ThemeData theme) {
    final transaction = draft.transaction;
    String? categoryName;
    if (transaction != null) {
      for (final item in _categories) {
        if (item.id == transaction.categoryId) {
          categoryName = item.name;
          break;
        }
      }
    }
    final color = draft.error != null
        ? theme.colorScheme.error
        : draft.isPossibleDuplicate
        ? theme.colorScheme.tertiary
        : theme.colorScheme.onSurfaceVariant;
    final text = transaction == null
        ? 'Row ${draft.sourceLine}: ${draft.error}'
        : 'Row ${draft.sourceLine}: ${DateFormat.yMd().format(transaction.date)} • '
              '${transaction.type.label} • ${transaction.amountCents / 100} • '
              '${categoryName ?? ''}'
              '${draft.isPossibleDuplicate ? ' • Possible duplicate' : ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }

  void _initializeCategoryMappings() {
    final table = _table;
    if (table == null) return;
    final values = widget.repository.getSourceCategories(
      table,
      _columns[ImportColumn.category],
    );
    final mappings = <String, int>{};
    for (final sourceName in values) {
      final normalized = widget.repository.normalizeCategoryName(sourceName);
      for (final category in _categories) {
        if (widget.repository.normalizeCategoryName(category.name) ==
            normalized) {
          mappings[normalized] = category.id;
          break;
        }
      }
    }
    _categoryMappings = mappings;
  }

  Future<void> _pickFile() async {
    _previewRequest++;
    setState(() {
      _isLoading = true;
      _isPreviewing = false;
      _error = null;
      _table = null;
      _drafts = const [];
      _categories = const [];
      _fileName = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }
      final picked = result.files.first;
      Uint8List? bytes = picked.bytes;
      if (bytes == null && picked.path != null) {
        bytes = await File(picked.path!).readAsBytes();
      }
      if (bytes == null) {
        throw const FileSystemException('The selected file could not be read.');
      }

      final table = await widget.repository.parseFile(bytes, picked.name);
      final categories = await widget.repository.getCategories();
      if (!mounted) return;
      setState(() {
        _table = table;
        _categories = categories;
        _fileName = picked.name;
        _columns = widget.repository.suggestColumns(table.headers);
        _defaultCategoryId = null;
        _defaultType = null;
        _includePossibleDuplicates = false;
        _initializeCategoryMappings();
        _isLoading = false;
      });
      await _refreshPreview();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not read the file: $error';
      });
    }
  }

  Future<void> _downloadTemplate({required bool asExcel}) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _templateMessage = null;
    });
    try {
      final categories = asExcel
          ? await widget.repository.getCategories()
          : const <ImportCategory>[];
      final bytes = asExcel
          ? widget.repository.buildExcelTemplate(categories)
          : widget.repository.buildCsvTemplate();
      final extension = asExcel ? 'xlsx' : 'csv';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Fynza transaction template',
        fileName: 'fynza_transaction_template.$extension',
        type: FileType.custom,
        allowedExtensions: [extension],
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _templateMessage = path == null
            ? null
            : 'Template saved. Add your rows, then choose the file above.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not save the template: $error';
      });
    }
  }

  Future<void> _refreshPreview() async {
    final table = _table;
    if (table == null) return;
    final request = ++_previewRequest;
    setState(() => _isPreviewing = true);
    try {
      final drafts = await widget.repository.preview(
        table: table,
        columns: _columns,
        categoryMappings: _categoryMappings,
        defaultCategoryId: _defaultCategoryId,
        categories: _categories,
        defaultType: _defaultType,
      );
      if (!mounted || request != _previewRequest) return;
      setState(() {
        _drafts = drafts;
        _isPreviewing = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _previewRequest) return;
      setState(() {
        _isPreviewing = false;
        _error = 'Could not preview the import: $error';
      });
    }
  }

  Future<void> _importRows() async {
    setState(() {
      _isImporting = true;
      _error = null;
    });
    try {
      final result = await widget.repository.importTransactions(
        _drafts,
        includePossibleDuplicates: _includePossibleDuplicates,
      );
      if (mounted) Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isImporting = false;
        _error = 'Import failed: $error';
      });
    }
  }
}
