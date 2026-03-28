/// Assets configuration class for managing app assets.
///
/// This class contains string constants for all asset paths used throughout the app.
/// Use this class to reference assets consistently and avoid hardcoding paths.
class Assets {
  Assets._();

  /// Path to the splash screen image asset.
  static const String splashImg = 'assets/images/splash/splash.png';

  /// Path to the onboarding image asset.
  static const String onboardingImg = 'assets/images/onboarding_img.png';

  /// Path to the Google logo asset.
  static const String googleLogo = 'assets/images/google.png';

  /// Path to the Lottie animation asset for email verification.
  static const String emailVerifAnimation =
      'assets/animations/lottie/email_verif.json';
}
