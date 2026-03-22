import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fst_book_it/data/repositories/locale_repository.dart';
import 'package:fst_book_it/data/services/locale_service.dart';
import 'package:mocktail/mocktail.dart';

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  late MockLocaleService mockService;
  late LocaleRepository repository;

  setUp(() {
    mockService = MockLocaleService();
    repository = LocaleRepository(localeService: mockService);
  });

  test('LocaleRepository getCachedLocale returns correct Locale object', () {
    // arrange
    when(() => mockService.getCachedLocale()).thenReturn('fr');

    // act
    final result = repository.getCachedLocale();

    // assert
    expect(result, const Locale('fr'));
  });

  test('LocaleRepository setLocale returns true when save succeeds', () async {
    // arrange
    when(() => mockService.saveLocale('en')).thenAnswer((_) async {});

    // act
    final result = await repository.setLocale(const Locale('en'));

    // assert
    expect(result, true);
    verify(() => mockService.saveLocale('en')).called(1);
  });

  test('LocaleRepository setLocale returns false when save throws', () async {
    // arrange
    when(() => mockService.saveLocale('en')).thenThrow(Exception('failure'));

    // act
    final result = await repository.setLocale(const Locale('en'));

    // assert
    expect(result, false);
    verify(() => mockService.saveLocale('en')).called(1);
  });
}
