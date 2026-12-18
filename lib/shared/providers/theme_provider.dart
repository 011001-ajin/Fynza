import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/database_provider.dart';
import '../domain/repositories/theme_repository.dart';
import '../models/app_font_settings.dart';
import '../models/app_theme_mode.dart';
import '../models/app_theme_style.dart';
import '../models/appearance_preferences.dart';

final initialDynamicColorPaletteProvider = Provider<DynamicColorPalette?>(
  (ref) => null,
);

final dynamicColorPaletteProvider =
    StateNotifierProvider<DynamicColorPaletteNotifier, DynamicColorPalette?>((
      ref,
    ) {
      return DynamicColorPaletteNotifier(
        ref.watch(themeRepositoryProvider),
        initialPalette: ref.watch(initialDynamicColorPaletteProvider),
      );
    });

class DynamicColorPaletteNotifier
    extends StateNotifier<DynamicColorPalette?> {
  final ThemeRepository _repository;

  DynamicColorPaletteNotifier(
    this._repository, {
    DynamicColorPalette? initialPalette,
  }) : super(initialPalette) {
    refresh();
  }

  Future<void> refresh() async {
    final palette = await _repository.getDynamicColorPalette();
    if (!mounted) return;
    if (palette != null || state == null) {
      state = palette;
    }
  }
}

final deviceFontsProvider = FutureProvider<List<DeviceFontInfo>>((ref) {
  return ref.watch(themeRepositoryProvider).getAvailableDeviceFonts();
});

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, AppThemeMode>(
  (ref) {
    return ThemeModeNotifier(ref.watch(themeRepositoryProvider));
  },
);

class ThemeModeNotifier extends StateNotifier<AppThemeMode> {
  final ThemeRepository _repository;

  ThemeModeNotifier(this._repository) : super(_repository.getThemeMode());

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _repository.setThemeMode(mode);
    state = mode;
  }
}

final appearancePreferencesProvider =
    StateNotifierProvider<AppearancePreferencesNotifier, AppearancePreferences>(
      (ref) {
        return AppearancePreferencesNotifier(
          ref.watch(themeRepositoryProvider),
        );
      },
    );

class AppearancePreferencesNotifier
    extends StateNotifier<AppearancePreferences> {
  final ThemeRepository _repository;

  AppearancePreferencesNotifier(this._repository)
    : super(_repository.getAppearancePreferences());

  Future<void> update(
    AppearancePreferences Function(AppearancePreferences current) transform,
  ) async {
    final updated = transform(state);
    await _repository.setAppearancePreferences(updated);
    state = updated;
  }

  Future<void> selectDeviceFont(DeviceFontInfo info) async {
    await _repository.ensureDeviceFontLoaded(info);
    final updated = state.copyWith(
      fontOption: AppFontOption.device,
      deviceFontPath: info.filePath,
      deviceFontName: info.displayName,
      deviceFontFamily: info.familyName,
    );
    await _repository.setAppearancePreferences(updated);
    state = updated;
  }

  Future<CustomFontInfo?> pickAndApplyCustomFont() async {
    final info = await _repository.pickAndInstallCustomFont();
    if (info == null) return null;

    final updated = state.copyWith(
      fontOption: AppFontOption.custom,
      customFontPath: info.filePath,
      customFontName: info.displayName,
      customFontFamily: info.familyName,
    );
    await _repository.setAppearancePreferences(updated);
    state = updated;
    return info;
  }

  Future<void> removeCustomFont() async {
    await _repository.removeCustomFont(state.customFontPath);
    final updated = state.copyWith(
      clearCustomFont: true,
      fontOption: state.fontOption == AppFontOption.custom
          ? AppFontOption.googleSans
          : state.fontOption,
    );
    await _repository.setAppearancePreferences(updated);
    state = updated;
  }

  Future<void> resetTypography() async {
    final updated = state.copyWith(
      fontOption: AppFontOption.googleSans,
      fontScale: 1.0,
      fontWeight: AppFontWeightOption.regular,
      letterSpacingOffset: 0.0,
      lineHeightScale: 1.0,
    );
    await _repository.setAppearancePreferences(updated);
    state = updated;
  }

  Future<void> resetToDefaults() async {
    await _repository.removeCustomFont(state.customFontPath);
    const defaults = AppearancePreferences();
    await _repository.setAppearancePreferences(defaults);
    state = defaults;
  }
}
