import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fst_book_it/ui/login/view_model/log_in_view_model.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/locale_repository.dart';
import 'data/services/auth_service.dart';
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
import 'ui/onboarding/view_model/onboarding_view_model.dart';
import 'ui/signup/view_model/sign_up_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize AppConfig (SharedPreferences)
  await AppConfig.init();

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
    TextTheme textTheme = createTextTheme(
      context: context,
      displayFontFamily: AppFonts.displayFont,
      bodyFontFamily: AppFonts.bodyFont,
    );

    MaterialTheme theme = MaterialTheme(textTheme);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageViewModel>(
          create: (_) => LanguageViewModel(
            repository: LocaleRepository(localeService: LocaleService()),
          ),
        ),
        ChangeNotifierProvider<OnboardingViewModel>(
          create: (_) => OnboardingViewModel(
            AuthRepository(
              authService: AuthService(),
              profileImageService: ProfileImageService(),
            ),
          ),
        ),
        ChangeNotifierProvider<SignUpViewModel>(
          create: (_) => SignUpViewModel(
            authRepository: AuthRepository(
              authService: AuthService(),
              profileImageService: ProfileImageService(),
            ),
          ),
        ),
        ChangeNotifierProvider<LogInViewModel>(
          create: (context) => LogInViewModel(
            authRepository: AuthRepository(
              authService: AuthService(),
              profileImageService: ProfileImageService(),
            ),
          ),
        ),
        ChangeNotifierProvider<EmailVerifViewModel>(
          create: (context) => EmailVerifViewModel(
            authRepository: AuthRepository(
              authService: AuthService(),
              profileImageService: ProfileImageService(),
            ),
          ),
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
