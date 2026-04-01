import 'package:go_router/go_router.dart';

import '../ui/email_verif/view/email_verif_view.dart';
import '../ui/navbar/view/narbar_view.dart';
import '../ui/login/view/login_view.dart';
import '../ui/onboarding/view/onboarding_view.dart';
import '../ui/profile/view/profile_view.dart';
import '../ui/signup/view/sign_up_view.dart';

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
      builder: (context, state) => SignUpView(),
    ),

    /// Route for the home screen.
    GoRoute(
      path: NavBarView.routeName,
      builder: (context, state) => const NavBarView(),
    ),

    /// Route for the login screen.
    GoRoute(
      path: LoginView.routeName,
      builder: (context, state) => LoginView(),
    ),

    /// Route for the profile screen.
    GoRoute(
      path: ProfileView.routeName,
      builder: (context, state) => const ProfileView(),
    ),

    /// Route for the email verification screen.
    GoRoute(
      path: EmailVerifView.routeName,
      builder: (context, state) => const EmailVerifView(),
    ),
  ],
);
