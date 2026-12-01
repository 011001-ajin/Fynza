/// Built-in and user-supplied font choices for the app.
enum AppFontOption {
  googleSans(label: 'Google Sans', fontFamily: 'Google Sans'),
  systemDefault(label: 'System Default', fontFamily: null),
  serif(label: 'Serif', fontFamily: 'serif'),
  monospace(label: 'Monospace', fontFamily: 'monospace'),
  custom(label: 'Custom Font', fontFamily: null);

  const AppFontOption({required this.label, required this.fontFamily});

  final String label;
  final String? fontFamily;

  static AppFontOption fromName(String? value) {
    return AppFontOption.values.firstWhere(
      (option) => option.name == value,
      orElse: () => AppFontOption.googleSans,
    );
  }
}

/// Global font weight adjustment relative to the base Material text theme.
enum AppFontWeightOption {
  light(label: 'Light'),
  regular(label: 'Regular'),
  medium(label: 'Medium'),
  bold(label: 'Bold');

  const AppFontWeightOption({required this.label});

  final String label;

  static AppFontWeightOption fromName(String? value) {
    return AppFontWeightOption.values.firstWhere(
      (option) => option.name == value,
      orElse: () => AppFontWeightOption.regular,
    );
  }
}

/// Metadata for a custom font file imported from the device.
class CustomFontInfo {
  final String filePath;
  final String displayName;
  final String familyName;

  const CustomFontInfo({
    required this.filePath,
    required this.displayName,
    required this.familyName,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomFontInfo &&
          filePath == other.filePath &&
          displayName == other.displayName &&
          familyName == other.familyName;

  @override
  int get hashCode => Object.hash(filePath, displayName, familyName);
}
