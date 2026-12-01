enum AppThemeMode {
  system(label: 'System', description: 'Follow device theme'),
  light(label: 'Light', description: 'Always use light theme'),
  dark(label: 'Dark', description: 'Always use dark theme');

  const AppThemeMode({required this.label, required this.description});

  final String label;
  final String description;

  static AppThemeMode fromName(String? value) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => AppThemeMode.system,
    );
  }
}
