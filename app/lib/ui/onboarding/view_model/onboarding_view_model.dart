import 'package:flutter/material.dart';
import '../../../data/repositories/locale_repository.dart';

/// ViewModel for managing app locale using ChangeNotifier.
/// Exposes the current locale and provides methods to change it.
class OnboardingViewModel extends ChangeNotifier {
  final LocaleRepository _repository;

  late Locale _currentLocale;

  OnboardingViewModel(this._repository) {
    _initializeLocale();
  }

  /// Initialize the locale from the cached value.
  void _initializeLocale() {
    _currentLocale = _repository.getCachedLocale();
  }

  /// Get the current locale.
  Locale get currentLocale => _currentLocale;

  /// Change the app locale.
  /// Notifies listeners after successful change.
  Future<void> changeLocale(Locale locale) async {
    final success = await _repository.setLocale(locale);
    if (success) {
      _currentLocale = locale;
      notifyListeners();
    }
  }
}
