import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/currency_service.dart';
import 'core/services/custom_font_service.dart';
import 'core/services/dynamic_color_service.dart';
import 'core/services/theme_service.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/capture_constants.dart';
import 'core/di/database_provider.dart';
import 'shared/models/app_font_settings.dart';
import 'shared/models/app_theme_mode.dart';
import 'shared/models/app_theme_style.dart';
import 'shared/providers/theme_provider.dart';
import 'shared/widgets/app_alert_host.dart';
import 'features/auto_capture/data/services/capture_preferences_service.dart';
import 'features/auto_capture/data/services/auto_capture_scheduler.dart';
import 'features/backup/data/services/auto_backup_scheduler.dart';
import 'features/backup/data/services/backup_preferences_service.dart';
import 'features/navigation/app_route_factory.dart';
import 'features/navigation/presentation/views/main_scaffold.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  try {
    final themeService = ThemeService(prefs);
    var appearance = themeService.getAppearancePreferences();
    final fontService = CustomFontService();
    if (appearance.hasCustomFont) {
      final loaded = await fontService.loadSavedFont(
        filePath: appearance.customFontPath!,
        familyName: appearance.customFontFamily!,
      );
      if (!loaded) {
        appearance = appearance.copyWith(
          clearCustomFont: true,
          fontOption: appearance.fontOption == AppFontOption.custom
              ? AppFontOption.googleSans
              : appearance.fontOption,
        );
        await themeService.setAppearancePreferences(appearance);
      }
    }
    if (appearance.hasDeviceFont) {
      final loaded = await fontService.loadSavedFont(
        filePath: appearance.deviceFontPath!,
        familyName: appearance.deviceFontFamily!,
      );
      if (!loaded) {
        appearance = appearance.copyWith(
          clearDeviceFont: true,
          fontOption: appearance.fontOption == AppFontOption.device
              ? AppFontOption.googleSans
              : appearance.fontOption,
        );
        await themeService.setAppearancePreferences(appearance);
      }
    }
  } catch (e) {
    debugPrint('Custom font startup load failed: ${e.runtimeType}');
  }

  DynamicColorPalette? initialDynamicPalette;
  try {
    initialDynamicPalette = await DynamicColorService()
        .getDynamicColorPalette();
  } catch (e) {
    debugPrint('Dynamic color load failed: ${e.runtimeType}');
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        capturePreferencesServiceProvider.overrideWithValue(
          CapturePreferencesService(prefs),
        ),
        initialDynamicColorPaletteProvider.overrideWithValue(
          initialDynamicPalette,
        ),
      ],
      child: const FynzaApp(),
    ),
  );

  // Initialize background tasks without blocking initial frame rendering
  try {
    final scheduler = AutoBackupScheduler(BackupPreferencesService(prefs));
    await scheduler.initialize();
    if (CaptureConstants.isEnabled) {
      await AutoCaptureScheduler.registerPeriodicDrain();
    }
  } catch (e) {
    debugPrint('Background task initialization failed: ${e.runtimeType}');
  }
}

class FynzaApp extends ConsumerWidget {
  const FynzaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appThemeMode = ref.watch(themeModeProvider);
    final appearance = ref.watch(appearancePreferencesProvider);
    final dynamicPalette = ref.watch(dynamicColorPaletteProvider);
    final themeMode = switch (appThemeMode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };

    final lightTheme = AppTheme.buildLightTheme(
      style: appearance.themeStyle,
      dynamicPalette: dynamicPalette,
      fontFamily: appearance.effectiveFontFamily,
      fontWeight: appearance.fontWeight,
      letterSpacingOffset: appearance.letterSpacingOffset,
      lineHeightScale: appearance.lineHeightScale,
    );
    final darkTheme = AppTheme.buildDarkTheme(
      style: appearance.themeStyle,
      dynamicPalette: dynamicPalette,
      amoledDark: appearance.amoledDark,
      fontFamily: appearance.effectiveFontFamily,
      fontWeight: appearance.fontWeight,
      letterSpacingOffset: appearance.letterSpacingOffset,
      lineHeightScale: appearance.lineHeightScale,
    );

    return MaterialApp(
      title: 'Fynza',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      onGenerateRoute: AppRouteFactory.onGenerateRoute,
      builder: (context, child) {
        final content = Stack(
          fit: StackFit.expand,
          children: [child ?? const SizedBox.shrink(), const AppAlertHost()],
        );
        if ((appearance.fontScale - 1.0).abs() < 0.001) {
          return content;
        }
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(appearance.fontScale)),
          child: content,
        );
      },
      home: const MainScaffold(),
    );
  }
}
