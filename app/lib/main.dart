import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/cache_repository.dart';
import 'data/repositories/locale_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/cache_service.dart';
import 'data/services/locale_service.dart';
import 'data/services/profile_image_service.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'routing/router.dart';
import 'ui/core/theme/app_fonts.dart';
import 'ui/core/theme/text_theme_builder.dart';
import 'ui/core/theme/theme.dart';
import 'ui/email_verif/view_model/email_verif_view_model.dart';
import 'ui/language/view_model/language_view_model.dart';
import 'ui/login/view_model/log_in_view_model.dart';
import 'ui/logout/view_model/log_out_view_model.dart';
import 'ui/onboarding/view_model/onboarding_view_model.dart';
import 'ui/signup/view_model/sign_up_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    // Enable verbose logging for debugging (remove in production)
    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  } else {
    // Disable logging in production
    OneSignal.Debug.setLogLevel(OSLogLevel.none);
  }

  // Initialize with your OneSignal App ID
  OneSignal.initialize("7639da69-e07e-4251-b6b9-fb46cba21e28");

  // Initialize AppConfig (SharedPreferences)
  await AppConfig.init();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = createTextTheme(
      context: context,
      displayFontFamily: AppFonts.displayFont,
      bodyFontFamily: AppFonts.bodyFont,
    );

    final theme = MaterialTheme(textTheme);

    final authService = AuthService();
    final profileImageService = ProfileImageService();
    final cacheService = CacheService();
    final localeService = LocaleService();

    final authRepository = AuthRepository(
      authService: authService,
      profileImageService: profileImageService,
    );
    final cacheRepository = CacheRepository(cacheService: cacheService);
    final localeRepository = LocaleRepository(localeService: localeService);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageViewModel>(
          create: (_) => LanguageViewModel(repository: localeRepository),
        ),
        ChangeNotifierProvider<OnboardingViewModel>(
          create: (_) => OnboardingViewModel(authRepository),
        ),
        ChangeNotifierProvider<SignUpViewModel>(
          create: (_) => SignUpViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider<LogInViewModel>(
          create: (context) => LogInViewModel(
            authRepository: authRepository,
            cacheRepository: cacheRepository,
          ),
        ),
        ChangeNotifierProvider<EmailVerifViewModel>(
          create: (context) =>
              EmailVerifViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider<LogOutViewModel>(
          create: (context) => LogOutViewModel(authRepository: authRepository),
        ),
      ],
      child: Consumer<LanguageViewModel>(
        builder: (context, languageVM, _) {
          return MaterialApp.router(
            title: 'FST BookIT',
            locale: languageVM.currentLocale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            themeMode: ThemeMode.light,
            theme: theme.light(),
            darkTheme: theme.dark(),
            routerConfig: router,
          );
        },
      ),
    );
  }
}
