import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/shared/custom_app_bar.dart';
import '../../home/view/home_view.dart';
import '../view_model/navbar_view_model.dart';
import '../../logout/view/log_out_view.dart';
import '../../onboarding/view/onboarding_view.dart';
import '../../profile/view/profile_view.dart';

/// Main authenticated landing screen.
///
/// Responsibilities:
/// - Displays top-level app chrome (app bar + drawer).
/// - Reacts to Firebase auth state and redirects unauthenticated users.
/// - Shows profile avatar in the app bar using data exposed by [NavBarViewModel].
/// - Triggers an initial, cache-first profile load when needed.
class NavBarView extends StatefulWidget {
  /// /navbar
  static String routeName = '/navbar';
  const NavBarView({super.key});

  @override
  State<NavBarView> createState() => _NavBarViewState();
}

class _NavBarViewState extends State<NavBarView> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NavBarViewModel>();
    final imageUrl = viewModel.profileImageUrl;
    final navLabels = viewModel.isAdmin
        ? const ['Feature One', 'Feature Two', 'Feature Three', 'Feature Four']
        : const ['Feature One', 'Feature Two', 'Feature Three', 'Feature Four'];
    final navIcons = viewModel.isAdmin
        ? const [
            Icons.admin_panel_settings,
            Icons.manage_accounts,
            Icons.analytics,
            Icons.settings,
          ]
        : const [Icons.school, Icons.groups, Icons.event, Icons.book];

    // Perform initial profile hydration once per view-model lifecycle.
    // This keeps the first render lightweight and avoids duplicate network calls.
    if (!viewModel.hasAttemptedInitialProfileLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<NavBarViewModel>().ensureProfileLoaded();
      });
    }

    // Surface non-blocking view-model errors to users as snackbars.
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        context.read<NavBarViewModel>().clearError();
      });
    }

    return Scaffold(
      appBar: CustomAppBar(
        leading: Builder(
          builder: (appBarContext) => IconButton(
            icon: const Icon(Icons.menu),
            // Use an AppBar-local context to resolve the correct Scaffold.
            onPressed: () => Scaffold.of(appBarContext).openDrawer(),
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
          InkWell(
            onTap: () {
              // Delegate full profile details to the dedicated profile screen.
              context.push(ProfileView.routeName);
            },
            borderRadius: BorderRadius.circular(12.0),
            child: CircleAvatar(
              radius: 16.0,
              backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
              child: imageUrl == null ? const Text('A') : null,
            ),
          ),
          SizedBox(width: 8.0),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: viewModel.authState,
        builder: (context, snapshot) {
          // Wait for the initial auth snapshot to avoid redirect flicker.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = snapshot.data;
          // Unauthenticated sessions are returned to onboarding.
          if (user == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.go(OnboardingView.routeName);
            });

            return const SizedBox.shrink();
          }

          final roleLabel = viewModel.isAdmin
              ? 'Admin'
              : (viewModel.isTeacherOrClub ? 'Teacher/Club' : 'Unknown');

          final displayedPages = <Widget>[
            const HomeView(),
            _FeaturePlaceholder(
              title: navLabels[1],
              roleLabel: roleLabel,
              email: user.email ?? '',
            ),
            _FeaturePlaceholder(
              title: navLabels[2],
              roleLabel: roleLabel,
              email: user.email ?? '',
            ),
            _FeaturePlaceholder(
              title: navLabels[3],
              roleLabel: roleLabel,
              email: user.email ?? '',
            ),
          ];

          return displayedPages[_currentIndex];
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: List.generate(
          4,
          (index) => BottomNavigationBarItem(
            icon: Icon(navIcons[index]),
            label: navLabels[index],
          ),
        ),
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

/// Simple placeholder widget for non-implemented features, showing user email and role.
class _FeaturePlaceholder extends StatelessWidget {
  final String title;
  final String roleLabel;
  final String email;

  const _FeaturePlaceholder({
    required this.title,
    required this.roleLabel,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('Role: $roleLabel'),
          const SizedBox(height: 8),
          Text('Welcome, $email!'),
        ],
      ),
    );
  }
}
