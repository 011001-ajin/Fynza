import 'package:flutter/material.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../domain/models/backup_export_format.dart';

class BackupExportOptionsSheet extends StatefulWidget {
  const BackupExportOptionsSheet({super.key});

  @override
  State<BackupExportOptionsSheet> createState() =>
      _BackupExportOptionsSheetState();
}

class _BackupExportOptionsSheetState extends State<BackupExportOptionsSheet> {
  final Set<BackupExportFormat> _formats = {BackupExportFormat.fynza};
  bool _includeUserData = true;

  void _toggleFormat(BackupExportFormat format) {
    setState(() {
      if (_formats.contains(format)) {
        _formats.remove(format);
      } else {
        _formats.add(format);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final formats = BackupExportFormat.values;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create backup',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose the formats to include. All selected files will be bundled into one ZIP archive.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.56,
            ),
            child: FadingScrollBoundary(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: formats.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 86,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemBuilder: (context, index) {
                        final format = formats[index];
                        final isSelected = _formats.contains(format);
                        return Material(
                          color: isSelected
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: ValueKey('backup-format-${format.name}'),
                            onTap: () => _toggleFormat(format),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _backupFormatIcon(format),
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          format.label,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                color: isSelected
                                                    ? colorScheme
                                                          .onPrimaryContainer
                                                    : colorScheme.onSurface,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '.${format.extension} • ${format.isRestorable ? 'Restorable' : 'View only'}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: isSelected
                                                    ? colorScheme
                                                          .onPrimaryContainer
                                                          .withValues(
                                                            alpha: 0.8,
                                                          )
                                                    : colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 18,
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.outline,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: _includeUserData
                          ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                          : colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _includeUserData
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        value: _includeUserData,
                        title: const Text(
                          'Include app settings & customizations',
                        ),
                        subtitle: const Text(
                          'Includes currency, appearance and layout, custom font, auto-capture preferences, and counterparty rules.',
                        ),
                        onChanged: (selected) {
                          setState(() => _includeUserData = selected);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'PDF is for viewing only. Structured formats can be restored in Fynza.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _formats.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(
                          BackupExportOptions(
                            formats: _formats,
                            includeUserData: _includeUserData,
                          ),
                        ),
                  child: const Text('Create ZIP backup'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _backupFormatIcon(BackupExportFormat format) => switch (format) {
  BackupExportFormat.fynza => Icons.archive_outlined,
  BackupExportFormat.json => Icons.data_object_rounded,
  BackupExportFormat.csv => Icons.table_chart_outlined,
  BackupExportFormat.excel => Icons.grid_on_outlined,
  BackupExportFormat.pdf => Icons.picture_as_pdf_outlined,
};
