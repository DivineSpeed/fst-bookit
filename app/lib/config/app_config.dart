import 'package:shared_preferences/shared_preferences.dart';

/// Central configuration for app-wide dependencies.
/// Initializes SharedPreferences once and provides it to services.
class AppConfig {
  static late final SharedPreferences _sharedPreferences;

  /// Initialize SharedPreferences.
  /// Call this in main() before anything else.
  static Future<void> init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
  }

  /// Get the initialized SharedPreferences instance.
  /// Throws if init() was not called first.
  static SharedPreferences get sharedPreferences {
    return _sharedPreferences;
  }
}
