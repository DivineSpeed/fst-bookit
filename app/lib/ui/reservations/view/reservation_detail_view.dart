import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../view_model/teacher_club_reservation_view_model.dart';

/// Full detail screen for a single reservation.
///
/// Shows all fields and allows cancellation if status is pending or approved.
class ReservationDetailView extends StatefulWidget {
  final String reservationId;

  const ReservationDetailView({super.key, required this.reservationId});

  @override
  State<ReservationDetailView> createState() => _ReservationDetailViewState();
}

class _ReservationDetailViewState extends State<ReservationDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<TeacherClubReservationViewModel>().loadDetail(
          token: token,
          id: widget.reservationId,
        );
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel reservation'),
        content: const Text(
          'Are you sure you want to cancel this reservation? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel reservation'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;

    final success = await context
        .read<TeacherClubReservationViewModel>()
        .cancelReservation(token: token, id: widget.reservationId);

    if (success && mounted) {
      Navigator.pop(context); // retour à la liste
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeacherClubReservationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // surface errors
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: colorScheme.error,
          ),
        );
        viewModel.clearError();
      });
    }

    if (viewModel.isLoadingDetail || viewModel.selectedReservation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reservation')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final r = viewModel.selectedReservation!;
    final canCancel = r.status == 'pending' || r.status == 'approved';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: const Text('Reservation Details'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Status banner ────────────────────────────────────────────
            _StatusBanner(status: r.status, adminNote: r.adminNote),
            const SizedBox(height: 20),

            // ── Resource ─────────────────────────────────────────────────
            _SectionTitle('Resource'),
            _InfoTile(
              icon: Icons.meeting_room_outlined,
              label: 'Name',
              value: r.resource.name,
            ),
            if (r.resource.location != null)
              _InfoTile(
                icon: Icons.location_on_outlined,
                label: 'Location',
                value: r.resource.location!,
              ),
            const SizedBox(height: 16),

            // ── Schedule ─────────────────────────────────────────────────
            _SectionTitle('Schedule'),
            _InfoTile(
              icon: Icons.calendar_today_outlined,
              label: 'Date',
              value: DateFormat('EEEE, dd MMMM yyyy')
                  .format(r.startTime.toLocal()),
            ),
            _InfoTile(
              icon: Icons.access_time_rounded,
              label: 'Time',
              value:
                  '${DateFormat('HH:mm').format(r.startTime.toLocal())} → '
                  '${DateFormat('HH:mm').format(r.endTime.toLocal())}',
            ),
            const SizedBox(height: 16),

            // ── Details ──────────────────────────────────────────────────
            if (r.purpose != null ||
                r.section != null ||
                r.club != null) ...[
              _SectionTitle('Details'),
              if (r.purpose != null)
                _InfoTile(
                  icon: Icons.description_outlined,
                  label: 'Purpose',
                  value: r.purpose!,
                ),
              if (r.section != null)
                _InfoTile(
                  icon: Icons.group_outlined,
                  label: 'Section',
                  value: r.section!,
                ),
              if (r.club != null)
                _InfoTile(
                  icon: Icons.people_outline,
                  label: 'Club',
                  value: r.club!,
                ),
              const SizedBox(height: 16),
            ],

            // ── Submitted on ─────────────────────────────────────────────
            Text(
              r.createdAt != null
                  ? 'Submitted on ${DateFormat('dd MMM yyyy, HH:mm').format(r.createdAt!.toLocal())}'
                  : 'Submitted on unknown date',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),

      // ── Cancel button ────────────────────────────────────────────────────
      bottomNavigationBar: canCancel
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: OutlinedButton.icon(
                  icon: viewModel.isCancelling
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.error,
                          ),
                        )
                      : Icon(Icons.cancel_outlined, color: colorScheme.error),
                  label: Text(
                    viewModel.isCancelling
                        ? 'Cancelling...'
                        : 'Cancel this reservation',
                    style: TextStyle(color: colorScheme.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: colorScheme.error),
                  ),
                  onPressed: viewModel.isCancelling ? null : _cancel,
                ),
              ),
            )
          : null,
    );
  }
}

// ── Status banner ─────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final String status;
  final String? adminNote;

  const _StatusBanner({required this.status, this.adminNote});

  static const _config = {
    'pending': (
      Color(0xFF854F0B),
      Color(0xFFFAEEDA),
      Icons.hourglass_top_rounded,
      'Pending approval',
      'Your reservation is waiting for admin approval.'
    ),
    'approved': (
      Color(0xFF3B6D11),
      Color(0xFFEAF3DE),
      Icons.check_circle_outline_rounded,
      'Approved ✅',
      'Your reservation has been approved.'
    ),
    'rejected': (
      Color(0xFFA32D2D),
      Color(0xFFFCEBEB),
      Icons.cancel_outlined,
      'Rejected',
      'Your reservation was rejected.'
    ),
    'cancelled': (
      Color(0xFF5F5E5A),
      Color(0xFFF1EFE8),
      Icons.block_rounded,
      'Cancelled',
      'This reservation was cancelled.'
    ),
    'completed': (
      Color(0xFF185FA5),
      Color(0xFFE6F1FB),
      Icons.done_all_rounded,
      'Completed',
      'This reservation has been completed.'
    ),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final icon = cfg?.$3 ?? Icons.info_outline;
    final title = cfg?.$4 ?? status;
    final subtitle = cfg?.$5 ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: textColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textColor.withValues(alpha: 0.8),
                ),
          ),
          if (adminNote != null && adminNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Admin note: $adminNote',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: textColor,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Section title ─────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

// ── Info tile ─────────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: colorScheme.onSurface.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                Text(value, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}