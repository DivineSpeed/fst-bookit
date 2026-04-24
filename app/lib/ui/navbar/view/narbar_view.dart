import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fst_book_it/ui/reservations/view/reservation_view.dart';
import 'package:fst_book_it/ui/resources/view/resources_view.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/shared/custom_app_bar.dart';
import '../../home/view/home_view.dart';
import '../../notification/view/notification_view.dart';
import '../../notification/view_model/notification_view_model.dart';
import '../../types/view/types_view.dart';
import '../view_model/navbar_view_model.dart';
import '../../logout/view/log_out_view.dart';
import '../../onboarding/view/onboarding_view.dart';
import '../../profile/view/profile_view.dart';

/// Authenticated navigation shell for the app.
///
/// Responsibilities:
/// - Renders the shared app chrome (app bar + drawer).
/// - Hosts a bottom navigation bar with role-based page sets.
/// - Redirects unauthenticated sessions back to onboarding.
/// - Displays the current user's avatar from [NavBarViewModel].
/// - Triggers a one-time cache-first profile hydration.
/// - Loads the notification unread count once at mount (initState),
///   so the badge appears immediately without requiring any user interaction.
class NavBarView extends StatefulWidget {
  static String routeName = '/navbar';
  const NavBarView({super.key});

  @override
  State<NavBarView> createState() => _NavBarViewState();
}

class _NavBarViewState extends State<NavBarView> {
  @override
  void initState() {
    super.initState();
    // Load the unread notification count as soon as the shell mounts.
    // Using addPostFrameCallback ensures the Provider tree is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final token = await NotificationViewModel.getToken();
      if (token != null && mounted) {
        context.read<NotificationViewModel>().loadUnreadCount(token: token);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NavBarViewModel>();
    final imageUrl = viewModel.profileImageUrl;
    final currentIndex = viewModel.currentIndex;

    final navLabels = viewModel.isAdmin
        ? const ['Home', 'Types', 'Resources', 'Reservations']
        : const ['Home', 'Resources', 'Reservations'];

    final navIcons = viewModel.isAdmin
        ? const [Icons.home, Icons.category, Icons.source, Icons.event]
        : const [Icons.home, Icons.source, Icons.event];

    // One-time cache-first profile hydration.
    if (!viewModel.hasAttemptedInitialProfileLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<NavBarViewModel>().ensureProfileLoaded();
      });
    }

    // Surface non-blocking errors as snackbars.
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
        context.read<NavBarViewModel>().clearError();
      });
    }

    return Scaffold(
      appBar: CustomAppBar(
        leading: Builder(
          builder: (appBarContext) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(appBarContext).openDrawer(),
          ),
        ),
        actions: [
          // ── Notification bell with unread badge ─────────────────────────
          Consumer<NotificationViewModel>(
            builder: (context, notifVM, _) {
              // NOTE: No loading call here — it is handled once in initState.
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () async {
                      final token = await NotificationViewModel.getToken();
                      if (token == null || !context.mounted) return;
                      // Load full list then open the screen.
                      context
                          .read<NotificationViewModel>()
                          .loadNotifications(token: token);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: context.read<NotificationViewModel>(),
                            child: const NotificationView(),
                          ),
                        ),
                      );
                    },
                  ),
                  if (notifVM.unreadCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            notifVM.unreadCount > 9
                                ? '9+'
                                : '${notifVM.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // ── Profile avatar ──────────────────────────────────────────────
          InkWell(
            onTap: () => context.push(ProfileView.routeName),
            borderRadius: BorderRadius.circular(12.0),
            child: CircleAvatar(
              radius: 16.0,
              backgroundImage:
                  imageUrl != null ? NetworkImage(imageUrl) : null,
              child: imageUrl == null ? const Text('A') : null,
            ),
          ),
          const SizedBox(width: 8.0),
        ],
      ),

      body: StreamBuilder<User?>(
        stream: viewModel.authState,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = snapshot.data;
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
          ];

          final displayedPages =
              viewModel.isAdmin ? adminPages : teacherClubPages;

          return displayedPages[currentIndex];
        },
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: viewModel.setIndex,
        type: BottomNavigationBarType.fixed,
        items: List.generate(
          navIcons.length,
          (i) => BottomNavigationBarItem(
            icon: Icon(navIcons[i]),
            label: navLabels[i],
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