import 'package:flutter/material.dart';

import '../../shared/models/app_font_settings.dart';
import '../../shared/models/app_theme_style.dart';

/// Central Material 3 theme for Fynza.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Google Sans';
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const double spacing4 = 4;
  static const double spacing8 = 8;
  static const double spacing12 = 12;
  static const double spacing16 = 16;
  static const double spacing24 = 24;
  static const double spacing32 = 32;

  // Warm Vanilla Cream Palette
  static const Color primaryAmber = Color(
    0xFFF6A63C,
  ); // Warm Apricot / Honey Amber
  static const Color scaffoldCream = Color(
    0xFFFDF8F3,
  ); // Warm cozy cream scaffold
  static const Color cardWhite = Color(0xFFFFFFFF); // Cloud white cards
  static const Color textCharcoal = Color(
    0xFF23201D,
  ); // Deep warm charcoal text
  static const Color textTaupe = Color(0xFF857E77); // Warm taupe for subtitles
  static const Color borderCream = Color(0xFFF0E7DC); // Soft hairline divider

  // Pastel Feature Accents (Expenses blush & Income mint)
  static const Color expenseCardBg = Color(0xFFFDECE9); // Soft rose blush
  static const Color expenseAccent = Color(0xFFD94136); // Warm coral red
  static const Color incomeCardBg = Color(0xFFE6F5EC); // Matcha mint
  static const Color incomeAccent = Color(0xFF238244); // Forest jade green
  static const Color expenseCardBgDark = Color(0xFF331D1C);
  static const Color expenseCardPressedBgDark = Color(0xFF482725);
  static const Color expenseAccentDark = Color(0xFFFF8A80);
  static const Color expenseCardPressedBg = Color(0xFFF9D5CF);
  static const Color incomeCardBgDark = Color(0xFF162D20);
  static const Color incomeCardPressedBgDark = Color(0xFF1E3E2C);
  static const Color incomeAccentDark = Color(0xFF81C784);
  static const Color incomeCardPressedBg = Color(0xFFD2EEDC);

  static Color incomeAmountColor(Brightness brightness) =>
      brightness == Brightness.dark ? incomeAccentDark : incomeAccent;

  static Color expenseAmountColor(Brightness brightness) =>
      brightness == Brightness.dark ? expenseAccentDark : expenseAccent;

  static const Color budgetWarningAccent = Color(0xFFF57F17);
  static const Color dashboardBudgetCardDark = Color(0xFF2E233C);
  static const Color dashboardBudgetCard = Color(0xFFF3ECFA);
  static const Color dashboardBudgetBadgeDark = Color(0xFF4A385E);
  static const Color dashboardBudgetBadge = Color(0xFFE2D4F5);
  static const Color dashboardBudgetAccent = Color(0xFF8E61C9);
  static const Color dashboardCategoryCardDark = Color(0xFF1E2D3B);
  static const Color dashboardCategoryCard = Color(0xFFEAF4FC);
  static const Color dashboardCategoryAccent = Color(0xFF2980B9);
  static const Color warmSurfaceHighlight = Color(0xFFF7F2EB);

  // Pastel Rainbow Chart Palette
  static const List<Color> pastelChartColors = [
    Color(0xFFF49E8C), // Pastel Peach (Food)
    Color(0xFF7DBCE6), // Soft Sky Blue (Transport)
    Color(0xFFC2A5E7), // Pastel Lilac (Shopping)
    Color(0xFFF7CE72), // Warm Sunlight (Entertainment)
    Color(0xFF7FDCB8), // Soft Seafoam (Others)
  ];

  static ThemeData get lightTheme => buildLightTheme();

  static ThemeData get darkTheme => buildDarkTheme();

  static ThemeData buildLightTheme({
    AppThemeStyle style = AppThemeStyle.amber,
    DynamicColorPalette? dynamicPalette,
    String? fontFamily = fontFamily,
    AppFontWeightOption fontWeight = AppFontWeightOption.regular,
    double letterSpacingOffset = 0.0,
    double lineHeightScale = 1.0,
  }) {
    return _buildTheme(
      brightness: Brightness.light,
      style: style,
      dynamicPalette: dynamicPalette,
      amoledDark: false,
      fontFamily: fontFamily,
      fontWeight: fontWeight,
      letterSpacingOffset: letterSpacingOffset,
      lineHeightScale: lineHeightScale,
    );
  }

  static ThemeData buildDarkTheme({
    AppThemeStyle style = AppThemeStyle.amber,
    DynamicColorPalette? dynamicPalette,
    bool amoledDark = false,
    String? fontFamily = fontFamily,
    AppFontWeightOption fontWeight = AppFontWeightOption.regular,
    double letterSpacingOffset = 0.0,
    double lineHeightScale = 1.0,
  }) {
    return _buildTheme(
      brightness: Brightness.dark,
      style: style,
      dynamicPalette: dynamicPalette,
      amoledDark: amoledDark,
      fontFamily: fontFamily,
      fontWeight: fontWeight,
      letterSpacingOffset: letterSpacingOffset,
      lineHeightScale: lineHeightScale,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppThemeStyle style,
    required DynamicColorPalette? dynamicPalette,
    required bool amoledDark,
    required String? fontFamily,
    required AppFontWeightOption fontWeight,
    required double letterSpacingOffset,
    required double lineHeightScale,
  }) {
    final isDark = brightness == Brightness.dark;
    final useDynamic = style == AppThemeStyle.dynamic && dynamicPalette != null;
    final seedColor = Color(
      useDynamic ? dynamicPalette.seedColorValue : style.seedColorValue,
    );
    final seededScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final baseSurfaceColor = isDark && amoledDark
        ? const Color(0xFF000000)
        : useDynamic
        ? Color(
            (isDark
                    ? dynamicPalette.darkSurfaceValue
                    : dynamicPalette.lightSurfaceValue) ??
                seededScheme.surface.toARGB32(),
          )
        : Color(isDark ? style.darkSurfaceValue : style.lightScaffoldValue);
    final surfaceColor = isDark && !amoledDark
        ? _tintDarkSurface(baseSurfaceColor, seedColor, 0.10)
        : baseSurfaceColor;
    final colorScheme = isDark
        ? seededScheme.copyWith(
            surface: surfaceColor,
            surfaceContainerLowest: _darkContainerColor(
              isAmoled: amoledDark,
              generatedColor: seededScheme.surfaceContainerLowest,
              seedColor: seedColor,
              tintAmount: 0.08,
            ),
            surfaceContainerLow: _darkContainerColor(
              isAmoled: amoledDark,
              generatedColor: seededScheme.surfaceContainerLow,
              seedColor: seedColor,
              tintAmount: 0.14,
            ),
            surfaceContainer: _darkContainerColor(
              isAmoled: amoledDark,
              generatedColor: seededScheme.surfaceContainer,
              seedColor: seedColor,
              tintAmount: 0.18,
            ),
            surfaceContainerHigh: _darkContainerColor(
              isAmoled: amoledDark,
              generatedColor: seededScheme.surfaceContainerHigh,
              seedColor: seedColor,
              tintAmount: 0.22,
            ),
            surfaceContainerHighest: _darkContainerColor(
              isAmoled: amoledDark,
              generatedColor: seededScheme.surfaceContainerHighest,
              seedColor: seedColor,
              tintAmount: 0.26,
            ),
          )
        : seededScheme.copyWith(surface: surfaceColor);

    final baseTextTheme = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FynzaPageTransitionsBuilder(),
          TargetPlatform.iOS: FynzaPageTransitionsBuilder(),
          TargetPlatform.macOS: FynzaPageTransitionsBuilder(),
          TargetPlatform.windows: FynzaPageTransitionsBuilder(),
          TargetPlatform.linux: FynzaPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FynzaPageTransitionsBuilder(),
        },
      ),
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: surfaceColor,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 48),
          animationDuration: const Duration(milliseconds: 160),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 48),
          animationDuration: const Duration(milliseconds: 160),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          animationDuration: const Duration(milliseconds: 160),
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(animationDuration: Duration(milliseconds: 160)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(
          colorScheme.surfaceContainerHigh,
        ),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16),
        ),
        constraints: const BoxConstraints(minHeight: 56),
        textStyle: WidgetStatePropertyAll(
          TextStyle(color: colorScheme.onSurface),
        ),
        hintStyle: WidgetStatePropertyAll(
          TextStyle(color: colorScheme.onSurfaceVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      textTheme: buildTextTheme(
        baseTextTheme,
        fontFamily: fontFamily,
        fontWeight: fontWeight,
        letterSpacingOffset: letterSpacingOffset,
        lineHeightScale: lineHeightScale,
      ),
    );
  }

  static Color _tintDarkSurface(Color surface, Color seed, double amount) {
    return Color.alphaBlend(seed.withValues(alpha: amount), surface);
  }

  static Color _darkContainerColor({
    required bool isAmoled,
    required Color generatedColor,
    required Color seedColor,
    required double tintAmount,
  }) {
    final baseColor = isAmoled ? const Color(0xFF000000) : generatedColor;
    return _tintDarkSurface(baseColor, seedColor, tintAmount);
  }

  /// Applies the selected font family and typography attributes cleanly.
  static TextTheme buildTextTheme(
    TextTheme base, {
    String? fontFamily = fontFamily,
    AppFontWeightOption fontWeight = AppFontWeightOption.regular,
    double letterSpacingOffset = 0.0,
    double lineHeightScale = 1.0,
  }) {
    final themed = fontFamily == null
        ? base
        : base.apply(fontFamily: fontFamily);

    final headingWeight = switch (fontWeight) {
      AppFontWeightOption.light => FontWeight.w400,
      AppFontWeightOption.regular => FontWeight.w500,
      AppFontWeightOption.medium => FontWeight.w600,
      AppFontWeightOption.bold => FontWeight.w700,
    };

    final bodyWeight = switch (fontWeight) {
      AppFontWeightOption.light => FontWeight.w300,
      AppFontWeightOption.regular => null,
      AppFontWeightOption.medium => FontWeight.w500,
      AppFontWeightOption.bold => FontWeight.w600,
    };

    TextStyle? adjustStyle(
      TextStyle? style, {
      FontWeight? weight,
      double? baseHeight,
    }) {
      if (style == null) return null;
      final effectiveHeight = baseHeight != null
          ? baseHeight * lineHeightScale
          : ((lineHeightScale - 1.0).abs() > 0.001
                ? (style.height ?? 1.3) * lineHeightScale
                : style.height);
      final effectiveLetterSpacing = letterSpacingOffset.abs() > 0.001
          ? (style.letterSpacing ?? 0.0) + letterSpacingOffset
          : style.letterSpacing;
      return style.copyWith(
        fontWeight: weight ?? style.fontWeight,
        height: effectiveHeight,
        letterSpacing: effectiveLetterSpacing,
      );
    }

    return themed.copyWith(
      displayLarge: adjustStyle(themed.displayLarge, weight: headingWeight),
      displayMedium: adjustStyle(themed.displayMedium, weight: headingWeight),
      displaySmall: adjustStyle(themed.displaySmall, weight: headingWeight),
      headlineLarge: adjustStyle(themed.headlineLarge, weight: headingWeight),
      headlineMedium: adjustStyle(themed.headlineMedium, weight: headingWeight),
      headlineSmall: adjustStyle(themed.headlineSmall, weight: headingWeight),
      titleLarge: adjustStyle(themed.titleLarge, weight: headingWeight),
      titleMedium: adjustStyle(themed.titleMedium, weight: headingWeight),
      titleSmall: adjustStyle(themed.titleSmall, weight: headingWeight),
      bodyLarge: adjustStyle(
        themed.bodyLarge,
        weight: bodyWeight,
        baseHeight: 1.5,
      ),
      bodyMedium: adjustStyle(
        themed.bodyMedium,
        weight: bodyWeight,
        baseHeight: 1.45,
      ),
      bodySmall: adjustStyle(themed.bodySmall, weight: bodyWeight),
      labelLarge: adjustStyle(themed.labelLarge, weight: bodyWeight),
      labelMedium: adjustStyle(themed.labelMedium, weight: bodyWeight),
      labelSmall: adjustStyle(themed.labelSmall, weight: bodyWeight),
    );
  }
}

class FynzaPageTransitionsBuilder extends PageTransitionsBuilder {
  const FynzaPageTransitionsBuilder();

  static const duration = Duration(milliseconds: 220);

  @override
  Duration get transitionDuration => duration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final cover = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeInCubic,
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(enter),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(enter),
        child: FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0.94).animate(cover),
          child: child,
        ),
      ),
    );
  }
}
