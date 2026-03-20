import 'package:go_router/go_router.dart';

import '../home_screen.dart';

/// GoRouter configuration for the FST BookIT application.
///
/// This router manages all navigation routes in the application using the `go_router` package.
final router = GoRouter(
  routes: [GoRoute(path: '/', builder: (context, state) => HomeScreen())],
);
