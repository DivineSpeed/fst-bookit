import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../navbar/view_model/navbar_view_model.dart';
import '../view_model/teacher_club_home_view_model.dart';

/// Home screen for teachers and clubs.
///
/// Shows:
/// - A personalised greeting.
/// - Summary stat chips: total reservations + pending count.
/// - A "New Reservation" CTA that navigates to the Resources tab.
/// - The user's upcoming (approved) reservations.
/// - A shortcut to view all reservations.
class TeacherClubHome extends StatefulWidget {
  const TeacherClubHome({super.key});

  @override
  State<TeacherClubHome> createState() => _TeacherClubHomeState();
}

class _TeacherClubHomeState extends State<TeacherClubHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    context.read<TeacherClubHomeViewModel>().loadHome();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TeacherClubHomeViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    // Surface errors
    final error = vm.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: colorScheme.error),
        );
        vm.clearError();
      });
    }

    return RefreshIndicator(
      onRefresh: vm.refresh,
      child: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _Header(
              userName: vm.userName,
              userRole: vm.userRole,
              colorScheme: colorScheme,
              textTheme: textTheme,
            ),
          ),

          if (vm.isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // ── Summary chips ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: _SummaryRow(
                total: vm.totalReservations,
                pending: vm.pendingCount,
              ),
            ),

            // ── Quick actions ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: _QuickActions(
                onNewReservation: () =>
                    // Resources tab = index 1 for teacher/club
                    context.read<NavBarViewModel>().setIndex(1),
                onMyReservations: () =>
                    context.read<NavBarViewModel>().setIndex(2),
              ),
            ),

            // ── Pending notice ─────────────────────────────────────────
            if (vm.pendingCount > 0)
              SliverToBoxAdapter(
                child: _PendingNotice(
                  count: vm.pendingCount,
                  onTap: () => context.read<NavBarViewModel>().setIndex(2),
                ),
              ),

            // ── Upcoming section title ─────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Row(
                  children: [
                    Text(
                      l10n.upcomingReservations,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          context.read<NavBarViewModel>().setIndex(2),
                      child: Text(l10n.viewAll),
                    ),
                  ],
                ),
              ),
            ),

            // ── Upcoming list ──────────────────────────────────────────
            if (vm.upcomingReservations.isEmpty)
              SliverToBoxAdapter(
                child: _EmptyUpcoming(
                  onBook: () => context.read<NavBarViewModel>().setIndex(1),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final r = vm.upcomingReservations[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: _UpcomingCard(reservation: r),
                    );
                  },
                  childCount: vm.upcomingReservations.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ],
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String userName;
  final String userRole;
  final ColorScheme colorScheme;
  final TextTheme textTheme;
  const _Header({
    required this.userName,
    required this.userRole,
    required this.colorScheme,
    required this.textTheme,
  });

  String _greeting(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hour = DateTime.now().hour;

    if (hour < 12) return l10n.goodMorning;
    if (hour < 17) return l10n.goodAfternoon;
    return l10n.goodEvening;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_greeting(context)},',
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            userName,
            style: textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (userRole.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                userRole[0].toUpperCase() + userRole.substring(1),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Summary row ────────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final int total;
  final int pending;
  const _SummaryRow({required this.total, required this.pending});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _SummaryChip(
              icon: Icons.event_note_rounded,
              label: l10n.totalBookings,
              value: '$total',
              color: colorScheme.primary,
              bg: colorScheme.primaryContainer.withValues(alpha: 0.25),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SummaryChip(
              icon: Icons.hourglass_top_rounded,
              label: l10n.pending,
              value: '$pending',
              color: const Color(0xFF854F0B),
              bg: const Color(0xFFFAEEDA),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bg;
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Quick actions ──────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  final VoidCallback onNewReservation;
  final VoidCallback onMyReservations;

  const _QuickActions({
    required this.onNewReservation,
    required this.onMyReservations,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.quickActions,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          // Primary CTA
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text(l10n.bookAResource),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onNewReservation,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.event_outlined,
                  label: l10n.myBookings,
                  color: const Color(0xFF185FA5),
                  bg: const Color(0xFFE6F1FB),
                  onTap: onMyReservations,
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Pending notice ─────────────────────────────────────────────────────────────

class _PendingNotice extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _PendingNotice({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFAEEDA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF854F0B).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              color: Color(0xFF854F0B),
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.youHavePendingReservations(count),
                style: const TextStyle(
                  color: Color(0xFF854F0B),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: Color(0xFF854F0B),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Upcoming reservation card ──────────────────────────────────────────────────

class _UpcomingCard extends StatelessWidget {
  final ReservationModel reservation;
  const _UpcomingCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final start = reservation.startTime.toLocal();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Date block
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('dd').format(start),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(start),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reservation.resource.name,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('HH:mm').format(start)} → '
                      '${DateFormat('HH:mm').format(reservation.endTime.toLocal())}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
                if (reservation.resource.location != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 12,
                        color: colorScheme.onSurface.withValues(alpha: 0.45),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          reservation.resource.location!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          // Approved badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3DE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Approved',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF3B6D11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty upcoming ─────────────────────────────────────────────────────────────

class _EmptyUpcoming extends StatelessWidget {
  final VoidCallback onBook;
  const _EmptyUpcoming({required this.onBook});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.event_available_outlined,
              size: 44,
              color: colorScheme.onSurface.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.noUpcomingReservations,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.bookAResource),
              onPressed: onBook,
            ),
          ],
        ),
      ),
    );
  }
}
