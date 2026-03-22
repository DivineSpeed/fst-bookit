import 'package:flutter/material.dart';

import '../services/locale_service.dart';

/// Repository for handling locale-related operations.
/// Provides an abstraction layer between the service and viewmodel.
class LocaleRepository {
  final LocaleService _localeService;

  LocaleRepository({required LocaleService localeService})
    : _localeService = localeService;

  /// Get the cached locale as a Locale object.
  Locale getCachedLocale() {
    final localeCode = _localeService.getCachedLocale();
    return Locale(localeCode);
  }

  /// Save the selected locale.
  /// Returns true if successful, false otherwise.
  Future<bool> setLocale(Locale locale) async {
    try {
      await _localeService.saveLocale(locale.languageCode);
      return true;
    } catch (e) {
      return false;
    }
  }
}
