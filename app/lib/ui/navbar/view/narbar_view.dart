import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fst_book_it/ui/reservations/view/reservation_view.dart';
import 'package:fst_book_it/ui/resources/view/resources_view.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../history/view/history_view.dart';
import '../../home/view/home_view.dart';
import '../../language/view/language_view.dart';
import '../../types/view/types_view.dart';
import '../view_model/navbar_view_model.dart';
import '../../logout/view/log_out_view.dart';
import '../../onboarding/view/onboarding_view.dart';
import '../../profile/view/profile_view.dart';

/// Authenticated navigation shell for the app.
///
/// Responsibilities:
/// - Renders the shared app chrome (app bar + drawer).
/// - Hosts a 4-item bottom navigation bar with role-based page sets.
/// - Redirects unauthenticated sessions back to onboarding.
/// - Displays the current user's avatar from [NavBarViewModel].
/// - Triggers a one-time cache-first profile hydration.
class NavBarView extends StatefulWidget {
  /// Route path used by [GoRouter] for this navigation shell.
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
    final l10n = AppLocalizations.of(context)!;
    final imageUrl = viewModel.profileImageUrl;
    final navLabels = viewModel.isAdmin
        ? [
            l10n.navLabelHome,
            l10n.navLabelTypes,
            l10n.navLabelResources,
            l10n.navLabelReservations,
          ]
        : [
            l10n.navLabelHome,
            l10n.navLabelResources,
            l10n.navLabelReservations,
            l10n.navLabelHistory,
          ];
    final navIcons = viewModel.isAdmin
        // Admin icons
        ? const [
            Icons.home,
            Icons.category,
            Icons.source,
            Icons.event,
          ]
        // Regular user icons
        : const [
            Icons.home,
            Icons.source,
            Icons.event,
            Icons.history,
          ];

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

          final adminPages = <Widget>[
            const HomeView(),
            const TypesView(),
            const ResourcesView(),
            const ReservationView(),
          ];

          final teacherClubPages = <Widget>[
            const HomeView(),
            const ResourcesView(),
            const ReservationView(),
            const HistoryView(),
          ];

          final displayedPages = viewModel.isAdmin
              ? adminPages
              : teacherClubPages;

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
              children: const [
                LogOutView(),
                LanguageSelectorButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
