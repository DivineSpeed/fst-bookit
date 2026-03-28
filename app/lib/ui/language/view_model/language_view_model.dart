import 'package:flutter/material.dart';

import '../../../data/repositories/locale_repository.dart';

class LanguageViewModel extends ChangeNotifier {
  final LocaleRepository _localeRepository;

  late Locale _currentLocale;

  LanguageViewModel({required LocaleRepository repository})
    : _localeRepository = repository {
    _initializeLocale();
  }

  Locale get currentLocale => _currentLocale;

  void _initializeLocale() {
    _currentLocale = _localeRepository.getCachedLocale();
  }

  Future<void> changeLocale(Locale locale) async {
    final success = await _localeRepository.setLocale(locale);
    if (success) {
      _currentLocale = locale;
      notifyListeners();
    }
  }
}
