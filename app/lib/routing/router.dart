import 'package:go_router/go_router.dart';

import '../ui/onboarding/view/onboarding_view.dart';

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
  ],
);
