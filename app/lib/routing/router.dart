import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/profile_image_service.dart';
import '../home_screen.dart';
import '../ui/onboarding/view/onboarding_view.dart';
import '../ui/signup/view/sign_up_view.dart';
import '../ui/signup/view_model/sign_up_view_model.dart';

/// GoRouter configuration for the FST BookIT application.
///
/// This router manages all navigation routes in the application using the `go_router` package.
final router = GoRouter(
  initialLocation: OnboardingView.routeName,
  routes: [
    /// Route for the onboarding screen.
    GoRoute(
      path: OnboardingView.routeName,
      builder: (context, state) => OnboardingView(),
    ),

    /// Route for the sign-up screen.
    GoRoute(
      path: SignUpView.routeName,
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => SignUpViewModel(
          authRepository: AuthRepository(
            authService: AuthService(),
            profileImageService: ProfileImageService(),
          ),
        ),
        child: SignUpView(),
      ),
    ),

    /// Route for the home screen.
    GoRoute(
      path: HomeScreen.routeName,
      builder: (context, state) => HomeScreen(),
    ),
  ],
);
