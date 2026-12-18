import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/app_font_settings.dart';
import 'custom_font_service.dart';

/// Discovers device-installed fonts offline and loads them for preview/use.
class SystemFontService {
  static const MethodChannel _channel = MethodChannel(
    'io.fynza.app/system_fonts',
  );

  final CustomFontService _fontLoaderService;
  final Set<String> _loadedFamilies = <String>{};
  List<DeviceFontInfo>? _cachedDeviceFonts;

  SystemFontService({CustomFontService? fontLoaderService})
    : _fontLoaderService = fontLoaderService ?? CustomFontService();

  Future<List<DeviceFontInfo>> getAvailableDeviceFonts() async {
    if (_cachedDeviceFonts != null) return _cachedDeviceFonts!;
    if (!Platform.isAndroid) {
      _cachedDeviceFonts = const [];
      return const [];
    }

    try {
      final rawList = await _channel.invokeMethod<List<Object?>>(
        'getAvailableFonts',
      );
      if (rawList == null) return const [];

      final fonts = <DeviceFontInfo>[];
      final seenPaths = <String>{};
      for (final item in rawList) {
        if (item is! Map) continue;
        final filePath = item['filePath'] as String?;
        final displayName = item['displayName'] as String?;
        final familyName = item['familyName'] as String?;
        if (filePath == null ||
            filePath.isEmpty ||
            displayName == null ||
            displayName.isEmpty ||
            familyName == null ||
            familyName.isEmpty ||
            !seenPaths.add(filePath)) {
          continue;
        }
        fonts.add(
          DeviceFontInfo(
            filePath: filePath,
            displayName: displayName,
            familyName: familyName,
          ),
        );
      }
      _cachedDeviceFonts = fonts;
      return fonts;
    } on PlatformException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  Future<bool> ensureDeviceFontLoaded(DeviceFontInfo font) async {
    if (_loadedFamilies.contains(font.familyName)) return true;
    final loaded = await _fontLoaderService.loadSavedFont(
      filePath: font.filePath,
      familyName: font.familyName,
    );
    if (loaded) {
      _loadedFamilies.add(font.familyName);
    }
    return loaded;
  }

  Future<List<DeviceFontInfo>> loadAvailableDeviceFontsForPreview() async {
    final fonts = await getAvailableDeviceFonts();
    final ready = <DeviceFontInfo>[];
    for (final font in fonts) {
      if (await ensureDeviceFontLoaded(font)) {
        ready.add(font);
      }
    }
    return ready;
  }
}

final systemFontServiceProvider = Provider<SystemFontService>(
  (ref) => SystemFontService(
    fontLoaderService: ref.watch(customFontServiceProvider),
  ),
);
