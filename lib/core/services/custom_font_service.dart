import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../shared/models/app_font_settings.dart';

/// Handles picking, copying, and registering custom TTF/OTF fonts locally.
class CustomFontService {
  static const _fontDirName = 'custom_fonts';

  Future<CustomFontInfo?> pickAndInstallCustomFont() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['ttf', 'otf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final picked = result.files.single;
    final bytes = await _readPickedBytes(picked);
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Selected font file is empty or unreadable.');
    }

    final ext = _extensionFor(picked.name);
    if (ext != 'ttf' && ext != 'otf') {
      throw const FormatException('Please choose a .ttf or .otf font file.');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final fontDir = Directory('${docsDir.path}${Platform.pathSeparator}$_fontDirName');
    if (!await fontDir.exists()) {
      await fontDir.create(recursive: true);
    } else {
      // Remove older copied font files so storage stays clean
      await for (final entity in fontDir.list()) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final targetPath =
        '${fontDir.path}${Platform.pathSeparator}custom_font_$timestamp.$ext';
    await File(targetPath).writeAsBytes(bytes, flush: true);

    final familyName = 'FynzaCustomFont_$timestamp';
    await loadFontFromBytes(familyName: familyName, bytes: bytes);

    return CustomFontInfo(
      filePath: targetPath,
      displayName: _friendlyFontName(picked.name),
      familyName: familyName,
    );
  }

  Future<bool> loadSavedFont({
    required String filePath,
    required String familyName,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return false;
      await loadFontFromBytes(familyName: familyName, bytes: bytes);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> removeCustomFont(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> loadFontFromBytes({
    required String familyName,
    required Uint8List bytes,
  }) async {
    final loader = FontLoader(familyName);
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  Future<Uint8List?> _readPickedBytes(PlatformFile picked) async {
    if (picked.bytes != null && picked.bytes!.isNotEmpty) {
      return picked.bytes!;
    }
    final path = picked.path;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        return file.readAsBytes();
      }
    }
    return null;
  }

  String _extensionFor(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return '';
    return filename.substring(dot + 1).toLowerCase();
  }

  String _friendlyFontName(String filename) {
    final dot = filename.lastIndexOf('.');
    final base = dot > 0 ? filename.substring(0, dot) : filename;
    return base.trim().isEmpty ? 'Custom Font' : base.trim();
  }
}

final customFontServiceProvider = Provider<CustomFontService>(
  (ref) => CustomFontService(),
);
