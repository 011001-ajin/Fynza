import '../../core/services/custom_font_service.dart';
import '../../core/services/dynamic_color_service.dart';
import '../../core/services/system_font_service.dart';
import '../../core/services/theme_service.dart';
import '../../shared/domain/repositories/theme_repository.dart';
import '../../shared/models/app_font_settings.dart';
import '../../shared/models/app_theme_mode.dart';
import '../../shared/models/app_theme_style.dart';
import '../../shared/models/appearance_preferences.dart';

class ThemeRepositoryImpl implements ThemeRepository {
  final ThemeService _service;
  final CustomFontService _fontService;
  final SystemFontService _systemFontService;
  final DynamicColorService _dynamicColorService;

  const ThemeRepositoryImpl(
    this._service,
    this._fontService,
    this._systemFontService,
    this._dynamicColorService,
  );

  @override
  AppThemeMode getThemeMode() => _service.getThemeMode();

  @override
  Future<void> setThemeMode(AppThemeMode mode) => _service.setThemeMode(mode);

  @override
  AppearancePreferences getAppearancePreferences() =>
      _service.getAppearancePreferences();

  @override
  Future<void> setAppearancePreferences(AppearancePreferences preferences) =>
      _service.setAppearancePreferences(preferences);

  @override
  Future<DynamicColorPalette?> getDynamicColorPalette() =>
      _dynamicColorService.getDynamicColorPalette();

  @override
  Future<List<DeviceFontInfo>> getAvailableDeviceFonts() =>
      _systemFontService.loadAvailableDeviceFontsForPreview();

  @override
  Future<bool> ensureDeviceFontLoaded(DeviceFontInfo font) =>
      _systemFontService.ensureDeviceFontLoaded(font);

  @override
  Future<CustomFontInfo?> pickAndInstallCustomFont() =>
      _fontService.pickAndInstallCustomFont();

  @override
  Future<void> removeCustomFont(String? filePath) =>
      _fontService.removeCustomFont(filePath);

  @override
  Future<bool> loadSavedCustomFont({
    required String filePath,
    required String familyName,
  }) => _fontService.loadSavedFont(filePath: filePath, familyName: familyName);
}
