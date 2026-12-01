import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/app_theme_style.dart';

/// Reads wallpaper-derived dynamic color tokens from Android via MethodChannel.
class DynamicColorService {
  static const MethodChannel _channel = MethodChannel(
    'io.fynza.app/dynamic_color',
  );

  Future<DynamicColorPalette?> getDynamicColorPalette() async {
    if (!Platform.isAndroid) return null;

    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getDynamicColors',
      );
      if (raw == null) return null;
      final seed = raw['seedColor'];
      if (seed is! int) return null;

      return DynamicColorPalette(
        seedColorValue: seed,
        lightSurfaceValue: raw['lightSurface'] as int?,
        darkSurfaceValue: raw['darkSurface'] as int?,
      );
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }
}

final dynamicColorServiceProvider = Provider<DynamicColorService>(
  (ref) => DynamicColorService(),
);
