import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/shared/models/app_theme_style.dart';

void main() {
  test('light and dark themes use Google Sans', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(theme.textTheme.bodyMedium?.fontFamily, AppTheme.fontFamily);
    }
  });

  test('app bars do not tint or elevate when content scrolls underneath', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
    }
  });

  test('text inputs and search bars share the same themed decoration', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final input = theme.inputDecorationTheme;
      final search = theme.searchBarTheme;
      final inputBorder = input.enabledBorder! as OutlineInputBorder;
      final searchShape = search.shape!.resolve({}) as RoundedRectangleBorder;

      expect(input.filled, isTrue);
      expect(search.backgroundColor!.resolve({}), input.fillColor);
      expect(searchShape.borderRadius, inputBorder.borderRadius);
      expect(searchShape.side.color, inputBorder.borderSide.color);
    }
  });

  test('page and button transitions use the app motion timings', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(
        theme.pageTransitionsTheme.builders.values,
        everyElement(isA<FynzaPageTransitionsBuilder>()),
      );
      expect(
        theme.filledButtonTheme.style?.animationDuration,
        const Duration(milliseconds: 160),
      );
      expect(
        theme.outlinedButtonTheme.style?.animationDuration,
        const Duration(milliseconds: 160),
      );
      expect(
        theme.textButtonTheme.style?.animationDuration,
        const Duration(milliseconds: 160),
      );
      expect(
        theme.iconButtonTheme.style?.animationDuration,
        const Duration(milliseconds: 160),
      );
    }

    expect(
      const FynzaPageTransitionsBuilder().transitionDuration,
      const Duration(milliseconds: 220),
    );
  });

  test('dark surfaces retain a visible tint from the selected palette', () {
    const palette = DynamicColorPalette(
      seedColorValue: 0xFF8E61C9,
      lightSurfaceValue: 0xFFF9F7FC,
      darkSurfaceValue: 0xFF141414,
    );
    final theme = AppTheme.buildDarkTheme(
      style: AppThemeStyle.dynamic,
      dynamicPalette: palette,
    );
    final surface = theme.colorScheme.surface.toARGB32();
    final cardSurface = theme.colorScheme.surfaceContainerLow.toARGB32();
    final surfaceGreen = (surface >> 8) & 0xFF;
    final surfaceBlue = surface & 0xFF;
    final cardGreen = (cardSurface >> 8) & 0xFF;
    final cardBlue = cardSurface & 0xFF;

    expect(surfaceBlue, greaterThan(surfaceGreen));
    expect(cardBlue, greaterThan(cardGreen));
    expect(cardSurface, isNot(surface));
    expect(theme.cardTheme.color?.toARGB32(), cardSurface);
  });

  test('AMOLED dark uses black background across every palette', () {
    for (final style in AppThemeStyle.presetStyles) {
      final theme = AppTheme.buildDarkTheme(style: style, amoledDark: true);

      expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(
        theme.colorScheme.surfaceContainerLow,
        isNot(const Color(0xFF000000)),
      );
      expect(theme.cardTheme.color, theme.colorScheme.surfaceContainerLow);
    }

    const palette = DynamicColorPalette(
      seedColorValue: 0xFF8E61C9,
      darkSurfaceValue: 0xFF141414,
    );
    final dynamicTheme = AppTheme.buildDarkTheme(
      style: AppThemeStyle.dynamic,
      dynamicPalette: palette,
      amoledDark: true,
    );

    expect(dynamicTheme.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(
      dynamicTheme.colorScheme.surfaceContainerLow,
      isNot(const Color(0xFF000000)),
    );
  });
}
