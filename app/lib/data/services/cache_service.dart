import '../../config/app_config.dart';

/// Service for lightweight key-value caching using SharedPreferences.
///
/// This service relies on [AppConfig.init] having been called during app startup.
class CacheService {
  /// Saves a string value.
  Future<bool> setString({required String key, required String value}) {
    return AppConfig.sharedPreferences.setString(key, value);
  }

  /// Reads a cached string value.
  String? getString({required String key}) {
    return AppConfig.sharedPreferences.getString(key);
  }

  /// Saves a boolean value.
  Future<bool> setBool({required String key, required bool value}) {
    return AppConfig.sharedPreferences.setBool(key, value);
  }

  /// Reads a cached boolean value.
  bool? getBool({required String key}) {
    return AppConfig.sharedPreferences.getBool(key);
  }

  /// Saves an integer value.
  Future<bool> setInt({required String key, required int value}) {
    return AppConfig.sharedPreferences.setInt(key, value);
  }

  /// Reads a cached integer value.
  int? getInt({required String key}) {
    return AppConfig.sharedPreferences.getInt(key);
  }

  /// Saves a double value.
  Future<bool> setDouble({required String key, required double value}) {
    return AppConfig.sharedPreferences.setDouble(key, value);
  }

  /// Reads a cached double value.
  double? getDouble({required String key}) {
    return AppConfig.sharedPreferences.getDouble(key);
  }

  /// Saves a list of strings.
  Future<bool> setStringList({
    required String key,
    required List<String> value,
  }) {
    return AppConfig.sharedPreferences.setStringList(key, value);
  }

  /// Reads a cached list of strings.
  List<String>? getStringList({required String key}) {
    return AppConfig.sharedPreferences.getStringList(key);
  }

  /// Checks whether a key exists in cache.
  bool containsKey({required String key}) {
    return AppConfig.sharedPreferences.containsKey(key);
  }

  /// Removes one key from cache.
  Future<bool> remove({required String key}) {
    return AppConfig.sharedPreferences.remove(key);
  }

  /// Clears all cached values.
  Future<bool> clear() {
    return AppConfig.sharedPreferences.clear();
  }
}
