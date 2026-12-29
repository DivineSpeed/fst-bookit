import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../../navbar/view_model/navbar_view_model.dart';
import '../view_model/admin_home_view_model.dart';

/// Admin dashboard home screen.
///
/// Displays:
/// - A rich header with admin name and today's date.
/// - 4 stat cards (total / pending / approved / rejected).
/// - Quick-action row (Reservations, Resources, Types).
/// - The full list of pending reservations sorted oldest-first.
class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminHomeViewModel>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminHomeViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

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
      color: colorScheme.primary,
      onRefresh: vm.refresh,
      child: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverToBoxAdapter(child: _AdminHeader(adminName: vm.adminName)),

          if (vm.isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // ── Stat cards ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _StatsGrid(
                total: vm.totalReservations,
                pending: vm.pendingCount,
                approved: vm.approvedCount,
                rejected: vm.rejectedCount,
              ),
            ),

            // ── Quick actions ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: _QuickActions(
                onReservations: () =>
                    context.read<NavBarViewModel>().setIndex(3),
                onResources: () => context.read<NavBarViewModel>().setIndex(2),
                onTypes: () => context.read<NavBarViewModel>().setIndex(1),
              ),
            ),

            // ── Pending section title ──────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 4),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 20,
                      decoration: BoxDecoration(
                        color: const Color(0xFF854F0B),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.awaitingApproval,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (vm.pendingCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAEEDA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${vm.pendingCount}',
                          style: const TextStyle(
                            color: Color(0xFF854F0B),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (vm.pendingCount > 0)
                      TextButton(
                        onPressed: () =>
                            context.read<NavBarViewModel>().setIndex(3),
                        child: Text(l10n.viewAll),
                      ),
                  ],
                ),
              ),
            ),

            // ── Pending list ───────────────────────────────────────────
            if (vm.pendingReservations.isEmpty)
              SliverToBoxAdapter(
                child: _EmptyPending(
                  onGo: () => context.read<NavBarViewModel>().setIndex(3),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: _PendingCard(
                      reservation: vm.pendingReservations[index],
                      index: index,
                    ),
                  ),
                  childCount: vm.pendingReservations.length,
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

class _AdminHeader extends StatelessWidget {
  final String adminName;
  const _AdminHeader({required this.adminName});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            Color.lerp(colorScheme.primary, colorScheme.primaryContainer, 0.6)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    DateFormat('EEEE, d MMMM yyyy').format(now),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.hello,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  adminName,
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          // Admin badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stat cards grid ────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final int total;
  final int pending;
  final int approved;
  final int rejected;
  const _StatsGrid({
    required this.total,
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: l10n.totalBookings,
                  value: total,
                  icon: Icons.event_note_rounded,
                  iconColor: colorScheme.onPrimaryContainer,
                  iconBg: colorScheme.primaryContainer,
                  valuColor: colorScheme.primary,
                  bg: colorScheme.surfaceContainerLow,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: l10n.pending,
                  value: pending,
                  icon: Icons.hourglass_top_rounded,
                  iconColor: const Color(0xFF854F0B),
                  iconBg: const Color(0xFFFAEEDA),
                  valuColor: const Color(0xFF854F0B),
                  bg: const Color(0xFFFAEEDA).withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: l10n.approved,
                  value: approved,
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: const Color(0xFF3B6D11),
                  iconBg: const Color(0xFFEAF3DE),
                  valuColor: const Color(0xFF3B6D11),
                  bg: const Color(0xFFEAF3DE).withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: l10n.rejected,
                  value: rejected,
                  icon: Icons.cancel_outlined,
                  iconColor: const Color(0xFFA32D2D),
                  iconBg: const Color(0xFFFCEBEB),
                  valuColor: const Color(0xFFA32D2D),
                  bg: const Color(0xFFFCEBEB).withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color valuColor;
  final Color bg;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.valuColor,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: valuColor,
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: valuColor.withValues(alpha: 0.7),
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
  final VoidCallback onReservations;
  final VoidCallback onResources;
  final VoidCallback onTypes;
  const _QuickActions({
    required this.onReservations,
    required this.onResources,
    required this.onTypes,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.event_outlined,
                  label: l10n.navLabelReservations,
                  color: colorScheme.primary,
                  onTap: onReservations,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  icon: Icons.source_outlined,
                  label: l10n.navLabelResources,
                  color: const Color(0xFF185FA5),
                  onTap: onResources,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  icon: Icons.category_outlined,
                  label: l10n.navLabelTypes,
                  color: const Color(0xFF3B6D11),
                  onTap: onTypes,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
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

// ── Pending reservation card ───────────────────────────────────────────────────

class _PendingCard extends StatelessWidget {
  final ReservationModel reservation;
  final int index;
  const _PendingCard({required this.reservation, required this.index});

  /// How long ago the reservation was submitted.
  String _waitingLabel() {
    final submitted = reservation.createdAt ?? reservation.startTime;
    final diff = DateTime.now().difference(submitted);
    if (diff.inDays >= 1) return 'Waiting ${diff.inDays}d';
    if (diff.inHours >= 1) return 'Waiting ${diff.inHours}h';
    return 'Just submitted';
  }

  Color _urgencyColor() {
    final submitted = reservation.createdAt ?? reservation.startTime;
    final days = DateTime.now().difference(submitted).inDays;
    if (days >= 2) return const Color(0xFFA32D2D);
    if (days >= 1) return const Color(0xFF854F0B);
    return const Color(0xFF3B6D11);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final urgency = _urgencyColor();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF854F0B).withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Left urgency bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: urgency,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Submission order badge
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAEEDA),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Color(0xFF854F0B),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reservation.resource.name,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Waiting label
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: urgency.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _waitingLabel(),
                            style: TextStyle(
                              color: urgency,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // User row
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: colorScheme.onSurface.withValues(alpha: 0.45),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          reservation.user != null
                              ? '${reservation.user!.name}  ·  ${reservation.user!.role}'
                              : 'Unknown user',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Date + time row
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: colorScheme.onSurface.withValues(alpha: 0.45),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat(
                            'EEE, d MMM yyyy',
                          ).format(reservation.startTime.toLocal()),
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: colorScheme.onSurface.withValues(alpha: 0.45),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${DateFormat('HH:mm').format(reservation.startTime.toLocal())}'
                          ' – ${DateFormat('HH:mm').format(reservation.endTime.toLocal())}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                    if (reservation.purpose != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.description_outlined,
                            size: 13,
                            color: colorScheme.onSurface.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              reservation.purpose!,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.55,
                                ),
                                fontStyle: FontStyle.italic,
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
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty pending ──────────────────────────────────────────────────────────────

class _EmptyPending extends StatelessWidget {
  final VoidCallback onGo;
  const _EmptyPending({required this.onGo});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 36),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF3DE).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF3B6D11).withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 44,
              color: Color(0xFF3B6D11),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.allCaughtUp,
              style: TextStyle(
                color: Color(0xFF3B6D11),
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.noPendingReservations,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF3B6D11).withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onGo,
              child: Text(l10n.viewAllReservations),
            ),
          ],
        ),
      ),
    );
  }
}
