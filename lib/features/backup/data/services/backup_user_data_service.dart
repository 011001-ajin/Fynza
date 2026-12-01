import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/currency_service.dart';
import '../../../../shared/models/app_currency.dart';
import '../../../../shared/models/app_theme_mode.dart';
import '../../../../shared/models/appearance_preferences.dart';
import '../../../../shared/models/app_font_settings.dart';
import '../../../auto_capture/domain/models/capture_status.dart';
import '../../domain/models/backup_failure.dart';

class BackupUserDataService {
  static const _themeModeKey = 'app_theme_mode';
  static const _appearanceKey = 'app_appearance_preferences';
  static const _captureModeKey = 'auto_capture_mode';
  static const _captureEnabledKey = 'auto_capture_master_enabled';
  static const _ignoredSendersKey = 'auto_capture_ignored_senders';

  final SharedPreferences _preferences;

  const BackupUserDataService(this._preferences);

  Future<Map<String, dynamic>> exportSettings(
    CurrencyService currencyService,
  ) async {
    final appearance = AppearancePreferences.decode(
      _preferences.getString(_appearanceKey),
    );
    final appearanceData = appearance.toJson()..['customFontPath'] = null;
    final result = <String, dynamic>{
      'currency_code': currencyService.getCurrency().code,
      'custom_currency': currencyService.getCustomDetails() == null
          ? null
          : {
              'symbol': currencyService.getCustomDetails()!.symbol,
              'code': currencyService.getCustomDetails()!.code,
              'name': currencyService.getCustomDetails()!.name,
            },
      _themeModeKey:
          _preferences.getString(_themeModeKey) ?? AppThemeMode.system.name,
      _appearanceKey: appearanceData,
      _captureModeKey:
          _preferences.getString(_captureModeKey) ??
          CaptureMode.reviewFirst.name,
      _captureEnabledKey: _preferences.getBool(_captureEnabledKey) ?? false,
      _ignoredSendersKey:
          _preferences.getStringList(_ignoredSendersKey) ?? const <String>[],
    };

    if (appearance.fontOption == AppFontOption.custom &&
        appearance.hasCustomFont) {
      final fontFile = File(appearance.customFontPath!);
      if (!await fontFile.exists()) {
        throw const StorageErrorFailure(
          'The selected custom font file is missing. Remove or reinstall it before backing up app settings.',
        );
      }
      final extension = fontFile.path.split('.').last.toLowerCase();
      if (extension != 'ttf' && extension != 'otf') {
        throw const StorageErrorFailure(
          'The selected custom font file has an unsupported format.',
        );
      }
      result['custom_font'] = {
        'extension': extension,
        'bytes': base64Encode(await fontFile.readAsBytes()),
      };
    }

    return result;
  }

  void validateSettings(Map<String, dynamic> settings) {
    _validateString(settings, 'currency_code');
    _validateString(settings, _themeModeKey);
    _validateString(settings, _captureModeKey);
    _validateBool(settings, _captureEnabledKey);
    _validateStringList(settings, _ignoredSendersKey);

    final customCurrency = settings['custom_currency'];
    if (settings.containsKey('custom_currency') &&
        customCurrency != null &&
        (customCurrency is! Map ||
            customCurrency['symbol'] is! String ||
            customCurrency['code'] is! String ||
            customCurrency['name'] is! String)) {
      throw const CorruptDataFailure('Invalid custom currency settings.');
    }

    final appearance = settings[_appearanceKey];
    if (settings.containsKey(_appearanceKey) &&
        appearance is! Map<String, dynamic>) {
      throw const CorruptDataFailure('Invalid appearance settings.');
    }
    if (appearance is Map<String, dynamic>) {
      try {
        AppearancePreferences.fromJson(appearance);
      } catch (_) {
        throw const CorruptDataFailure('Invalid appearance settings.');
      }
    }

    final customFont = settings['custom_font'];
    if (customFont != null) {
      if (customFont is! Map ||
          (customFont['extension'] != 'ttf' &&
              customFont['extension'] != 'otf') ||
          customFont['bytes'] is! String) {
        throw const CorruptDataFailure('Invalid custom font backup data.');
      }
      try {
        base64Decode(customFont['bytes'] as String);
      } on FormatException {
        throw const CorruptDataFailure('The custom font data is corrupted.');
      }
      if (appearance is! Map<String, dynamic>) {
        throw const CorruptDataFailure(
          'Custom font data is missing appearance settings.',
        );
      }
    }
  }

  Future<void> restoreSettings(
    Map<String, dynamic> settings,
    CurrencyService currencyService,
  ) async {
    validateSettings(settings);

    if (settings['currency_code'] case final String code) {
      await currencyService.setCurrency(AppCurrency.fromCode(code));
    }
    if (settings.containsKey('custom_currency')) {
      final custom = settings['custom_currency'];
      if (custom is Map) {
        await currencyService.setCustomDetails(
          CustomCurrencyDetails(
            symbol: custom['symbol'] as String,
            code: custom['code'] as String,
            name: custom['name'] as String,
          ),
        );
      } else {
        await currencyService.clearCustomDetails();
      }
    }
    if (settings[_themeModeKey] case final String mode) {
      await _preferences.setString(
        _themeModeKey,
        AppThemeMode.fromName(mode).name,
      );
    }
    if (settings[_appearanceKey]
        case final Map<String, dynamic> rawAppearance) {
      final appearance = Map<String, dynamic>.from(rawAppearance);
      final customFont = settings['custom_font'];
      if (customFont is Map) {
        final extension = customFont['extension'] as String;
        final bytes = base64Decode(customFont['bytes'] as String);
        final documents = await getApplicationDocumentsDirectory();
        final directory = Directory(
          '${documents.path}${Platform.pathSeparator}custom_fonts',
        );
        await directory.create(recursive: true);
        final file = File(
          '${directory.path}${Platform.pathSeparator}custom_font_backup_${DateTime.now().millisecondsSinceEpoch}.$extension',
        );
        await file.writeAsBytes(bytes, flush: true);
        appearance['customFontPath'] = file.path;
      } else {
        appearance['customFontPath'] = null;
        appearance['customFontName'] = null;
        appearance['customFontFamily'] = null;
        if (appearance['fontOption'] == AppFontOption.custom.name) {
          appearance['fontOption'] = AppFontOption.googleSans.name;
        }
      }
      await _preferences.setString(_appearanceKey, jsonEncode(appearance));
    }
    if (settings[_captureModeKey] case final String mode) {
      final validMode = CaptureMode.values.any((item) => item.name == mode)
          ? mode
          : CaptureMode.reviewFirst.name;
      await _preferences.setString(_captureModeKey, validMode);
    }
    if (settings[_captureEnabledKey] case final bool enabled) {
      await _preferences.setBool(_captureEnabledKey, enabled);
    }
    if (settings[_ignoredSendersKey] case final List senders) {
      await _preferences.setStringList(
        _ignoredSendersKey,
        senders.cast<String>(),
      );
    }
  }

  void _validateString(Map<String, dynamic> data, String key) {
    if (data.containsKey(key) && data[key] is! String) {
      throw CorruptDataFailure('Invalid $key setting.');
    }
  }

  void _validateBool(Map<String, dynamic> data, String key) {
    if (data.containsKey(key) && data[key] is! bool) {
      throw CorruptDataFailure('Invalid $key setting.');
    }
  }

  void _validateStringList(Map<String, dynamic> data, String key) {
    final values = data[key];
    if (data.containsKey(key) &&
        (values is! List || values.any((value) => value is! String))) {
      throw CorruptDataFailure('Invalid $key setting.');
    }
  }
}
