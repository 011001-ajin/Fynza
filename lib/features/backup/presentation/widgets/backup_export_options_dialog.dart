import 'package:flutter/material.dart';

import '../../domain/models/backup_export_format.dart';

class BackupExportOptionsDialog extends StatefulWidget {
  const BackupExportOptionsDialog({super.key});

  @override
  State<BackupExportOptionsDialog> createState() =>
      _BackupExportOptionsDialogState();
}

class _BackupExportOptionsDialogState extends State<BackupExportOptionsDialog> {
  final Set<BackupExportFormat> _formats = {BackupExportFormat.fynza};
  bool _includeUserData = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height * 0.7;
    return AlertDialog(
      title: const Text('Create backup'),
      content: SizedBox(
        width: 440,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose the formats to include. All selected files will be bundled into one ZIP archive.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                for (final format in BackupExportFormat.values)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _formats.contains(format),
                    title: Text(format.label),
                    subtitle: Text(format.description),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (selected) {
                      setState(() {
                        if (selected == true) {
                          _formats.add(format);
                        } else {
                          _formats.remove(format);
                        }
                      });
                    },
                  ),
                const Divider(),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _includeUserData,
                  title: const Text('Include app settings & customizations'),
                  subtitle: const Text(
                    'Includes currency, appearance and layout, custom font, auto-capture preferences, and counterparty rules.',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (selected) {
                    setState(() => _includeUserData = selected ?? false);
                  },
                ),
                Text(
                  'PDF is for viewing only. Structured formats can be restored in Fynza.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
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
      ],
    );
  }
}
