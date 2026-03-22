import 'package:flutter_test/flutter_test.dart';
import 'package:fst_book_it/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    // Mock initial values for SharedPreferences
    SharedPreferences.setMockInitialValues({});
    // Reset AppConfig before each test to ensure a clean state
    AppConfig.reset();
  });

  test('Accessing SharedPreferences before init throws error', () {
    //assert
    expect(() => AppConfig.sharedPreferences, throwsA(isA<Exception>()));
  });

  test('AppConfig initializes SharedPreferences correctly', () async {
    //arrange
    await AppConfig.init();

    //act
    final prefs = AppConfig.sharedPreferences;

    // assert
    expect(prefs, isNotNull);
  });

  test('Reset clears the instance', () async {
    //arrange
    await AppConfig.init();

    //act
    AppConfig.reset();

    //assert
    expect(() => AppConfig.sharedPreferences, throwsA(isA<Exception>()));
  });

  test('SharedPreferences can store and retrieve values', () async {
    //arrange
    await AppConfig.init();
    final prefs = AppConfig.sharedPreferences;

    //act
    await prefs.setString('key', 'value');

    //assert
    expect(prefs.getString('key'), 'value');
  });
}
