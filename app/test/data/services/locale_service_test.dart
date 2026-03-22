import 'package:flutter_test/flutter_test.dart';
import 'package:fst_book_it/data/services/locale_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fst_book_it/config/app_config.dart';

void main() {
  late LocaleService localeService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.reset();
    await AppConfig.init();

    localeService = LocaleService();
  });

  test('LocaleService returns default locale when nothing is saved', () {
    //act
    final locale = localeService.getCachedLocale();

    //assert
    expect(locale, 'en');
  });

  test('LocaleService returns saved locale when present', () async {
    //arrange
    await localeService.saveLocale('fr');

    //act
    final locale = localeService.getCachedLocale();

    //assert
    expect(locale, 'fr');
  });

  test('LocaleServiceoverwrites previously saved locale', () async {
    //arrange
    await localeService.saveLocale('en');
    await localeService.saveLocale('ar');

    //act
    final locale = localeService.getCachedLocale();

    //assert
    expect(locale, 'ar');
  });

  test('LocaleService persists value in SharedPreferences directly', () async {
    //arrange
    await localeService.saveLocale('de');

    //act
    final prefs = AppConfig.sharedPreferences;

    //assert
    expect(prefs.getString('app_locale'), 'de');
  });
}
