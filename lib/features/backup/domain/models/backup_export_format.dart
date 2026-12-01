enum BackupExportFormat {
  fynza(
    label: 'Fynza backup',
    extension: 'expbak',
    description: 'Compressed backup that can be restored in Fynza.',
    isRestorable: true,
  ),
  json(
    label: 'JSON',
    extension: 'json',
    description: 'Portable structured backup that can be restored.',
    isRestorable: true,
  ),
  csv(
    label: 'CSV bundle',
    extension: 'zip',
    description: 'Tables in a ZIP file; can be restored in Fynza.',
    isRestorable: true,
  ),
  excel(
    label: 'Excel workbook',
    extension: 'xlsx',
    description: 'Workbook that can be restored in Fynza.',
    isRestorable: true,
  ),
  pdf(
    label: 'PDF',
    extension: 'pdf',
    description: 'Readable snapshot; PDF files cannot be restored.',
    isRestorable: false,
  );

  const BackupExportFormat({
    required this.label,
    required this.extension,
    required this.description,
    required this.isRestorable,
  });

  final String label;
  final String extension;
  final String description;
  final bool isRestorable;
}

class BackupExportOptions {
  final Set<BackupExportFormat> formats;
  final bool includeUserData;

  BackupExportOptions({
    required Set<BackupExportFormat> formats,
    required this.includeUserData,
  }) : formats = Set.unmodifiable(formats);
}
