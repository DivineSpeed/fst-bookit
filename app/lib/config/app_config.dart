import 'package:shared_preferences/shared_preferences.dart';

/// Central configuration for app-wide dependencies.
/// Initializes SharedPreferences once and provides it to services.
class AppConfig {
  // Private constructor to prevent instantiation
  AppConfig._();

  /// SharedPreferences instance, initialized once at app startup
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

  /// Cloudinary cloud name
  static const String cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );

  /// Cloudinary API key
  static const String cloudinaryApiKey = String.fromEnvironment(
    'CLOUDINARY_API_KEY',
  );

  /// Cloudinary API secret
  static const String cloudinaryApiSecret = String.fromEnvironment(
    'CLOUDINARY_API_SECRET',
  );

  /// Cloudinary unsigned upload preset
  static const String uploadPreset = 'fst_book_it';

  /// Folder where profile images will be stored
  static const String profileImagesFolder = 'fst_book_it/profile_images';

  /// List of valid email domains for user authentication
  /// - Teachers: @fst.utm.tn
  /// - Students: @etudiant-fst.utm.tn
  static const List<String> validEmailDomains = [
    'fst.utm.tn',
    'etudiant-fst.utm.tn',
  ];

  /// Base URL for API calls
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fst-book-it-backend.vercel.app/api',
  );

  /// Central registry for backend API endpoint paths.
  static const String authSyncEndpoint = '/auth/sync';
  static const String authMeEndpoint = '/auth/me';
  static const String resourceTypesEndpoint = '/resource-types';
  static const String resourcesEndpoint = '/resources';
  static const String studentsEndpoint = '/students';

  /// Builds a full API URI from [apiBaseUrl] and a relative endpoint path.
  static Uri apiUri(String endpoint) => Uri.parse('$apiBaseUrl$endpoint');
}
