/// Curated Material 3 color palettes tailored to Fynza's warm aesthetic,
/// plus Android wallpaper-derived Dynamic Color.
enum AppThemeStyle {
  amber(
    label: 'Honey Amber',
    seedColorValue: 0xFFF6A63C,
    lightScaffoldValue: 0xFFFDF8F3,
    darkSurfaceValue: 0xFF191715,
  ),
  dynamic(
    label: 'Dynamic',
    seedColorValue: 0xFFF6A63C,
    lightScaffoldValue: 0xFFFDF8F3,
    darkSurfaceValue: 0xFF191715,
  ),
  terracotta(
    label: 'Terracotta',
    seedColorValue: 0xFFD96B43,
    lightScaffoldValue: 0xFFFDF7F4,
    darkSurfaceValue: 0xFF1B1615,
  ),
  sage(
    label: 'Sage Green',
    seedColorValue: 0xFF4F8A6E,
    lightScaffoldValue: 0xFFF6FAF7,
    darkSurfaceValue: 0xFF151917,
  ),
  teal(
    label: 'Sea Glass',
    seedColorValue: 0xFF2E7A7D,
    lightScaffoldValue: 0xFFF5FAFA,
    darkSurfaceValue: 0xFF141919,
  ),
  denim(
    label: 'Denim Blue',
    seedColorValue: 0xFF4B7BEC,
    lightScaffoldValue: 0xFFF6F8FC,
    darkSurfaceValue: 0xFF15171C,
  ),
  lavender(
    label: 'Soft Lavender',
    seedColorValue: 0xFF8E61C9,
    lightScaffoldValue: 0xFFF9F7FC,
    darkSurfaceValue: 0xFF18161C,
  ),
  rose(
    label: 'Rose Quartz',
    seedColorValue: 0xFFC95B78,
    lightScaffoldValue: 0xFFFDF6F8,
    darkSurfaceValue: 0xFF1B1517,
  ),
  cocoa(
    label: 'Warm Cocoa',
    seedColorValue: 0xFF8B6249,
    lightScaffoldValue: 0xFFFAF7F5,
    darkSurfaceValue: 0xFF1A1715,
  );

  const AppThemeStyle({
    required this.label,
    required this.seedColorValue,
    required this.lightScaffoldValue,
    required this.darkSurfaceValue,
  });

  final String label;
  final int seedColorValue;
  final int lightScaffoldValue;
  final int darkSurfaceValue;

  static List<AppThemeStyle> get presetStyles => values
      .where((style) => style != AppThemeStyle.dynamic)
      .toList(growable: false);

  static AppThemeStyle fromName(String? value) {
    return AppThemeStyle.values.firstWhere(
      (style) => style.name == value,
      orElse: () => AppThemeStyle.amber,
    );
  }
}

/// Colors extracted from the user's device wallpaper (Android 8.1+ / Material You).
class DynamicColorPalette {
  final int seedColorValue;
  final int? lightSurfaceValue;
  final int? darkSurfaceValue;

  const DynamicColorPalette({
    required this.seedColorValue,
    this.lightSurfaceValue,
    this.darkSurfaceValue,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DynamicColorPalette &&
          seedColorValue == other.seedColorValue &&
          lightSurfaceValue == other.lightSurfaceValue &&
          darkSurfaceValue == other.darkSurfaceValue;

  @override
  int get hashCode =>
      Object.hash(seedColorValue, lightSurfaceValue, darkSurfaceValue);
}
