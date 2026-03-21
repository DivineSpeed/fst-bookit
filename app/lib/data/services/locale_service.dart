import '../../config/app_config.dart';

/// Service for managing locale persistence using SharedPreferences.
/// SharedPreferences is injected from AppConfig, not initialized here.
class LocaleService {
  static const String _localeKey = 'app_locale';
  static const String _defaultLocale = 'en';

  /// Get the cached locale from SharedPreferences.
  /// Returns the default locale ('en') if not set.
  String getCachedLocale() {
    return AppConfig.sharedPreferences.getString(_localeKey) ?? _defaultLocale;
  }

  /// Save the locale to SharedPreferences.
  Future<void> saveLocale(String locale) async {
    await AppConfig.sharedPreferences.setString(_localeKey, locale);
  }
}
