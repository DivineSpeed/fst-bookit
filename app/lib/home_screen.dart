import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/services/auth_service.dart';
import 'ui/core/shared/custom_app_bar.dart';
import 'ui/logout/view/log_out_view.dart';
import 'ui/onboarding/view/onboarding_view.dart';

/// Placeholder Home screen of the FST BookIT application.
class HomeScreen extends StatelessWidget {
  static String routeName = '/home';
  const HomeScreen({super.key});

  static final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        leading: Builder(
          builder: (appBarContext) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(appBarContext).openDrawer(),
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
          InkWell(
            onTap: () {
              // Handle the button tap here
            },
            borderRadius: BorderRadius.circular(12.0),
            child: CircleAvatar(
              radius: 16.0,
              // Or AssetImage
              child: Text('A'),
            ),
          ),
          SizedBox(width: 8.0),
        ],
      ),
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
              children: [Text('Welcome, ${user.email}!')],
            ),
          );
        },
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 16,
              children: const [LogOutView()],
            ),
          ),
        ),
      ),
    );
  }
}
