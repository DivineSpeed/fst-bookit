import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fst_book_it/data/services/auth_service.dart';
import 'package:fst_book_it/ui/onboarding/view/onboarding_view.dart';
import 'package:go_router/go_router.dart';

/// Placeholder Home screen of the FST BookIT application.
class HomeScreen extends StatelessWidget {
  static String routeName = '/home';
  const HomeScreen({super.key});

  static final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: _authService.authState,
        builder: (context, snapshot) {
          // Avoid redirecting while stream is still resolving current auth state.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;

          // If the user is not authenticated, navigate back to onboarding.
          if (user == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.go(OnboardingView.routeName);
            });

            return const SizedBox.shrink();
          }

          /// Temporary UI with a log out button to test authentication flow.
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Welcome, ${user.email}!'),
                FilledButton(
                  onPressed: () => _authService.logOut(),
                  child: const Text('Log Out'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
