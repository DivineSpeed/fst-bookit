import 'package:shared_preferences/shared_preferences.dart';

/// Central configuration for app-wide dependencies.
/// Initializes SharedPreferences once and provides it to services.
class AppConfig {
  static SharedPreferences? _sharedPreferences;

  /// Initialize SharedPreferences.
  /// Call this in main() before anything else.
  static Future<void> init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
  }

  /// Get the initialized SharedPreferences instance.
  /// Throws if init() was not called first.
  static SharedPreferences get sharedPreferences {
    if (_sharedPreferences == null) {
      throw Exception('AppConfig not initialized');
    }
    return _sharedPreferences!;
  }

  /// Test helper to reset SharedPreferences (not for production use).
  static void reset() {
    _sharedPreferences = null;
  }
}
