import '../../models/app_font_settings.dart';
import '../../models/app_theme_mode.dart';
import '../../models/app_theme_style.dart';
import '../../models/appearance_preferences.dart';

abstract interface class ThemeRepository {
  AppThemeMode getThemeMode();
  Future<void> setThemeMode(AppThemeMode mode);
  AppearancePreferences getAppearancePreferences();
  Future<void> setAppearancePreferences(AppearancePreferences preferences);
  Future<DynamicColorPalette?> getDynamicColorPalette();
  Future<List<DeviceFontInfo>> getAvailableDeviceFonts();
  Future<bool> ensureDeviceFontLoaded(DeviceFontInfo font);
  Future<CustomFontInfo?> pickAndInstallCustomFont();
  Future<void> removeCustomFont(String? filePath);
  Future<bool> loadSavedCustomFont({
    required String filePath,
    required String familyName,
  });
}
