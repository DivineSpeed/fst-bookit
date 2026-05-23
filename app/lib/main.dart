import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/cache_repository.dart';
import 'data/repositories/issue_repository.dart';
import 'data/repositories/locale_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/reservation_repository.dart';
import 'data/repositories/resource_repository.dart';
import 'data/repositories/resource_type_repository.dart';
import 'data/repositories/student_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/cache_service.dart';
import 'data/services/issue_service.dart';
import 'data/services/locale_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/profile_image_service.dart';
import 'data/services/reservation_service.dart';
import 'data/services/resource_service.dart';
import 'data/services/resource_type_service.dart';
import 'data/services/student_service.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'routing/router.dart';
import 'ui/core/theme/app_fonts.dart';
import 'ui/core/theme/text_theme_builder.dart';
import 'ui/core/theme/theme.dart';
import 'ui/email_verif/view_model/email_verif_view_model.dart';
import 'ui/home/view_model/admin_home_view_model.dart';
import 'ui/home/view_model/home_view_model.dart';
import 'ui/home/view_model/teacher_club_home_view_model.dart';
import 'ui/issues/view_model/admin_issue_view_model.dart';
import 'ui/issues/view_model/issue_view_model.dart';
import 'ui/issues/view_model/teacher_club_issue_view_model.dart';
import 'ui/language/view_model/language_view_model.dart';
import 'ui/login/view_model/log_in_view_model.dart';
import 'ui/logout/view_model/log_out_view_model.dart';
import 'ui/navbar/view_model/navbar_view_model.dart';
import 'ui/notification/view_model/notification_view_model.dart';
import 'ui/onboarding/view_model/onboarding_view_model.dart';
import 'ui/profile/view_model/profile_view_model.dart';
import 'ui/reservations/view_model/admin_reservation_view_model.dart';
import 'ui/reservations/view_model/reservation_view_model.dart';
import 'ui/reservations/view_model/teacher_club_reservation_view_model.dart';
import 'ui/resources/view_model/resources_view_model.dart';
import 'ui/signup/view_model/sign_up_view_model.dart';
import 'ui/students/view_model/students_view_model.dart';
import 'ui/types/view_model/types_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  } else {
    OneSignal.Debug.setLogLevel(OSLogLevel.none);
  }

  OneSignal.initialize("7639da69-e07e-4251-b6b9-fb46cba21e28");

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
    final textTheme = createTextTheme(
      context: context,
      displayFontFamily: AppFonts.displayFont,
      bodyFontFamily: AppFonts.bodyFont,
    );

    final theme = MaterialTheme(textTheme);

    // ── Services ────────────────────────────────────────────────────────────
    final authService = AuthService();
    final profileImageService = ProfileImageService();
    final cacheService = CacheService();
    final localeService = LocaleService();
    final resourceService = ResourceService(authService: authService);
    final resourceTypeService = ResourceTypeService(authService: authService);
    final reservationService = ReservationService();
    final notificationService = NotificationService();
    final issueService = IssueService();
    final studentService = StudentService(authService: authService);

    // ── Repositories ────────────────────────────────────────────────────────
    final authRepository = AuthRepository(
      authService: authService,
      profileImageService: profileImageService,
    );
    final cacheRepository = CacheRepository(cacheService: cacheService);
    final localeRepository = LocaleRepository(localeService: localeService);
    final profileRepository = ProfileRepository(authRepository: authRepository);
    final resourceRepository = ResourceRepository(service: resourceService);
    final resourceTypeRepository = ResourceTypeRepository(
      service: resourceTypeService,
    );
    final reservationRepository = ReservationRepository(
      reservationService: reservationService,
    );
    final notificationRepository = NotificationRepository(
      notificationService: notificationService,
    );
    final issueRepository = IssueRepository(issueService: issueService);
    final studentRepository = StudentRepository(service: studentService);

    return MultiProvider(
      providers: [
        Provider<ResourceRepository>.value(value: resourceRepository),
        Provider<ResourceTypeRepository>.value(value: resourceTypeRepository),

        ChangeNotifierProvider<LanguageViewModel>(
          create: (_) => LanguageViewModel(repository: localeRepository),
        ),
        ChangeNotifierProvider<OnboardingViewModel>(
          create: (_) => OnboardingViewModel(authRepository),
        ),
        ChangeNotifierProvider<HomeViewModel>(
          create: (_) => HomeViewModel(profileRepository: profileRepository),
        ),
        ChangeNotifierProvider<ReservationViewModel>(
          create: (_) =>
              ReservationViewModel(profileRepository: profileRepository),
        ),
        ChangeNotifierProvider<AdminReservationViewModel>(
          create: (_) => AdminReservationViewModel(
            reservationRepository: reservationRepository,
          ),
        ),
        ChangeNotifierProvider<TeacherClubReservationViewModel>(
          create: (_) => TeacherClubReservationViewModel(
            reservationRepository: reservationRepository,
          ),
        ),
        // ── Issues ────────────────────────────────────────────────────────
        ChangeNotifierProvider<IssueViewModel>(
          create: (_) => IssueViewModel(profileRepository: profileRepository),
        ),
        ChangeNotifierProvider<AdminIssueViewModel>(
          create: (_) => AdminIssueViewModel(issueRepository: issueRepository),
        ),
        ChangeNotifierProvider<TeacherClubIssueViewModel>(
          create: (_) =>
              TeacherClubIssueViewModel(issueRepository: issueRepository),
        ),
        // ── Other ─────────────────────────────────────────────────────────
        ChangeNotifierProvider<NotificationViewModel>(
          create: (_) => NotificationViewModel(
            notificationRepository: notificationRepository,
          ),
        ),
        ChangeNotifierProvider<AdminHomeViewModel>(
          create: (_) => AdminHomeViewModel(
            profileRepository: profileRepository,
            reservationRepository: reservationRepository,
          ),
        ),
        ChangeNotifierProvider<TeacherClubHomeViewModel>(
          create: (_) => TeacherClubHomeViewModel(
            profileRepository: profileRepository,
            reservationRepository: reservationRepository,
            resourceRepository: resourceRepository,
          ),
        ),
        ChangeNotifierProvider<ResourcesViewModel>(
          create: (_) => ResourcesViewModel(
            resourceRepository: resourceRepository,
            profileRepository: profileRepository,
          ),
        ),
        ChangeNotifierProvider<NavBarViewModel>(
          create: (_) => NavBarViewModel(
            authRepository: authRepository,
            profileRepository: profileRepository,
          ),
        ),
        ChangeNotifierProvider<SignUpViewModel>(
          create: (_) => SignUpViewModel(
            authRepository: authRepository,
            profileRepository: profileRepository,
          ),
        ),
        ChangeNotifierProvider<LogInViewModel>(
          create: (_) => LogInViewModel(
            authRepository: authRepository,
            cacheRepository: cacheRepository,
            profileRepository: profileRepository,
          ),
        ),
        ChangeNotifierProvider<ProfileViewModel>(
          create: (_) => ProfileViewModel(profileRepository: profileRepository),
        ),
        ChangeNotifierProvider<EmailVerifViewModel>(
          create: (_) => EmailVerifViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider<LogOutViewModel>(
          create: (_) => LogOutViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TypesViewModel(
            resourceTypeRepository: resourceTypeRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              StudentsViewModel(studentRepository: studentRepository),
        ),
      ],
      child: Consumer<LanguageViewModel>(
        builder: (context, languageVM, _) {
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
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
