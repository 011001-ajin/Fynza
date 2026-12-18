/// Built-in, device-installed, and user-supplied font choices for the app.
enum AppFontOption {
  googleSans(label: 'Google Sans', fontFamily: 'Google Sans'),
  systemDefault(label: 'System Default', fontFamily: null),
  sansSerif(label: 'Sans Serif', fontFamily: 'sans-serif'),
  sansSerifLight(label: 'Sans Serif Light', fontFamily: 'sans-serif-light'),
  sansSerifMedium(label: 'Sans Serif Medium', fontFamily: 'sans-serif-medium'),
  sansSerifThin(label: 'Sans Serif Thin', fontFamily: 'sans-serif-thin'),
  sansSerifBlack(label: 'Sans Serif Black', fontFamily: 'sans-serif-black'),
  sansSerifCondensed(
    label: 'Sans Serif Condensed',
    fontFamily: 'sans-serif-condensed',
  ),
  sansSerifCondensedLight(
    label: 'Condensed Light',
    fontFamily: 'sans-serif-condensed-light',
  ),
  sansSerifCondensedMedium(
    label: 'Condensed Medium',
    fontFamily: 'sans-serif-condensed-medium',
  ),
  smallCaps(label: 'Small Caps', fontFamily: 'sans-serif-smallcaps'),
  serif(label: 'Serif', fontFamily: 'serif'),
  serifMonospace(label: 'Serif Monospace', fontFamily: 'serif-monospace'),
  monospace(label: 'Monospace', fontFamily: 'monospace'),
  casual(label: 'Casual', fontFamily: 'casual'),
  cursive(label: 'Cursive', fontFamily: 'cursive'),
  device(label: 'Device Font', fontFamily: null),
  custom(label: 'Custom Font', fontFamily: null);

  const AppFontOption({required this.label, required this.fontFamily});

  final String label;
  final String? fontFamily;

  static const List<AppFontOption> builtInFonts = [
    AppFontOption.googleSans,
    AppFontOption.systemDefault,
    AppFontOption.sansSerif,
    AppFontOption.sansSerifThin,
    AppFontOption.sansSerifLight,
    AppFontOption.sansSerifMedium,
    AppFontOption.sansSerifBlack,
    AppFontOption.sansSerifCondensed,
    AppFontOption.sansSerifCondensedLight,
    AppFontOption.sansSerifCondensedMedium,
    AppFontOption.smallCaps,
    AppFontOption.serif,
    AppFontOption.serifMonospace,
    AppFontOption.monospace,
    AppFontOption.casual,
    AppFontOption.cursive,
  ];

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

/// Metadata for a font discovered on the device's system font directories.
class DeviceFontInfo {
  final String filePath;
  final String displayName;
  final String familyName;

  const DeviceFontInfo({
    required this.filePath,
    required this.displayName,
    required this.familyName,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceFontInfo &&
          filePath == other.filePath &&
          displayName == other.displayName &&
          familyName == other.familyName;

  @override
  int get hashCode => Object.hash(filePath, displayName, familyName);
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
