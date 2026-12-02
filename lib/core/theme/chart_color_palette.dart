import 'package:flutter/material.dart';

class ChartColorPalette {
  ChartColorPalette._();

  static Color categoryColor(int colorValue, ThemeData theme) {
    final harmonized = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.28),
      Color(colorValue),
    );
    final hsl = HSLColor.fromColor(harmonized);
    final minLightness = theme.brightness == Brightness.dark ? 0.56 : 0.38;
    final maxLightness = theme.brightness == Brightness.dark ? 0.78 : 0.62;

    return hsl
        .withLightness(
          hsl.lightness.clamp(minLightness, maxLightness).toDouble(),
        )
        .toColor();
  }
}
