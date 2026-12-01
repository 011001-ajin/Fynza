import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/models/app_theme_mode.dart';
import '../../shared/models/appearance_preferences.dart';
import 'currency_service.dart';

class ThemeService {
  static const _keyThemeMode = 'app_theme_mode';
  static const _keyAppearancePreferences = 'app_appearance_preferences';

  final SharedPreferences _prefs;

  ThemeService(this._prefs);

  AppThemeMode getThemeMode() {
    return AppThemeMode.fromName(_prefs.getString(_keyThemeMode));
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs.setString(_keyThemeMode, mode.name);
  }

  AppearancePreferences getAppearancePreferences() {
    return AppearancePreferences.decode(
      _prefs.getString(_keyAppearancePreferences),
    );
  }

  Future<void> setAppearancePreferences(
    AppearancePreferences preferences,
  ) async {
    await _prefs.setString(_keyAppearancePreferences, preferences.encode());
  }
}

final themeServiceProvider = Provider<ThemeService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeService(prefs);
});
