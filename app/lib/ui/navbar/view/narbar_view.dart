import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../home/view/home_view.dart';
import '../../issues/view/issue_view.dart';
import '../../issues/view_model/admin_issue_view_model.dart';
import '../../notification/view/notification_view.dart';
import '../../notification/view_model/notification_view_model.dart';
import '../../language/view/language_view.dart';
import '../../logout/view/log_out_view.dart';
import '../../onboarding/view/onboarding_view.dart';
import '../../profile/view/profile_view.dart';
import '../../reservations/view/reservation_view.dart';
import '../../resources/view/resources_view.dart';
import '../../students/view/students_view.dart';
import '../../types/view/types_view.dart';
import '../view_model/navbar_view_model.dart';

/// Authenticated navigation shell for the app.
///
/// Role-based page sets:
/// - Admin    : Home | Types | Resources | Reservations (4 tabs)
/// - Teacher/Club: Home | Resources | Reservations | Issues (4 tabs)
///
/// The Issues tab for admins shows a badge with the count of open (unreviewed)
/// issue reports, loaded once at mount and decremented as issues are processed.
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Load notification unread count.
      final token = await NotificationViewModel.getToken();
      if (token != null && mounted) {
        context.read<NotificationViewModel>().loadUnreadCount(token: token);
      }
      // Load open-issue count for admin badge (no-op for non-admin token).
      final issueToken = await AdminIssueViewModel.getToken();
      if (issueToken != null && mounted) {
        context.read<AdminIssueViewModel>().loadOpenCount(token: issueToken);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NavBarViewModel>();
    final l10n = AppLocalizations.of(context)!;
    final imageUrl = viewModel.profileImageUrl;
    final currentIndex = viewModel.currentIndex;

    // ── Role-based nav config ──────────────────────────────────────────────
    final isAdmin = viewModel.isAdmin;
    final displayName =
        viewModel.profileName ??
        viewModel.profileEmail?.split('@').first ??
        l10n.navDrawerDefaultName;
    final displayEmail = viewModel.profileEmail ?? l10n.navDrawerNoEmail;
    final navLabels = isAdmin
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
            l10n.issues,
          ];

    final navIcons = isAdmin
        ? const [
            Icons.home,
            Icons.category,
            Icons.source,
            Icons.event,
          ]
        : const [
            Icons.home,
            Icons.source,
            Icons.event,
            Icons.report_problem_outlined,
          ];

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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        context.read<NavBarViewModel>().clearError();
      });
    }

    return Scaffold(
      appBar: CustomAppBar(
        leading: Builder(
          builder: (appBarContext) => Consumer<AdminIssueViewModel>(
            builder: (context, issueVM, _) {
              final badgeCount = isAdmin ? issueVM.openCountBadge : 0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(appBarContext).openDrawer(),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: _Badge(count: badgeCount),
                    ),
                ],
              );
            },
          ),
        ),
        actions: [
          // ── Notification bell with unread badge ────────────────────────
          Consumer<NotificationViewModel>(
            builder: (context, notifVM, _) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () async {
                      final token = await NotificationViewModel.getToken();
                      if (token == null || !context.mounted) return;
                      context.read<NotificationViewModel>().loadNotifications(
                        token: token,
                      );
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
                      child: _Badge(count: notifVM.unreadCount),
                    ),
                ],
              );
            },
          ),

          // ── Profile avatar ─────────────────────────────────────────────
          InkWell(
            onTap: () => context.push(ProfileView.routeName),
            borderRadius: BorderRadius.circular(12.0),
            child: CircleAvatar(
              radius: 16.0,
              backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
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

          // Admin: 4 pages. Teacher/Club: 4 pages (Issues replaces History).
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
            const IssueView(),
          ];

          final displayedPages = isAdmin ? adminPages : teacherClubPages;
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
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundImage: imageUrl != null
                                ? NetworkImage(imageUrl)
                                : null,
                            child: imageUrl == null
                                ? const Icon(Icons.person, size: 28)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.navDrawerWelcome,
                                  style: Theme.of(context).textTheme.labelLarge!
                                      .copyWith(
                                        color: Colors.white,
                                      ),
                                ),
                                Text(
                                  l10n.navDrawerName(displayName),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .copyWith(
                                        color: Colors.white,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.navDrawerEmail(displayEmail),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimaryContainer,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  viewModel.role?.name ??
                                      l10n.navDrawerRoleMember,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimaryContainer,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (viewModel.isAdmin)
                      Center(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.group),
                          title: Text(l10n.navDrawerStudents),
                          onTap: () {
                            Navigator.of(context).pop();
                            context.push(StudentsView.routeName);
                          },
                        ),
                      ),
                    if (viewModel.isAdmin)
                      Center(
                        child: Consumer<AdminIssueViewModel>(
                          builder: (context, issueVM, _) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(Icons.report_problem_outlined),
                                  if (issueVM.openCountBadge > 0)
                                    Positioned(
                                      right: -6,
                                      top: -4,
                                      child: _Badge(
                                        count: issueVM.openCountBadge,
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(l10n.issues),
                              onTap: () {
                                Navigator.of(context).pop();
                                context.push(IssueView.routeName);
                              },
                            );
                          },
                        ),
                      ),
                    if (viewModel.isAdmin) const Divider(height: 16),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    LanguageSelectorButton(),
                    const SizedBox(height: 8),
                    LogOutView(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Badge widget (shared between notification bell and bottom nav)

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          count > 9 ? '9+' : '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
