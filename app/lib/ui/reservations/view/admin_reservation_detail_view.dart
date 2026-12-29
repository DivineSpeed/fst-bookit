import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../view_model/admin_reservation_view_model.dart';

/// Full detail screen for a reservation — admin version.
///
/// Shows complete reservation info and allows approve / reject
/// with a mandatory admin note for rejection.
class AdminReservationDetailView extends StatefulWidget {
  final String reservationId;

  const AdminReservationDetailView({super.key, required this.reservationId});

  @override
  State<AdminReservationDetailView> createState() =>
      _AdminReservationDetailViewState();
}

class _AdminReservationDetailViewState
    extends State<AdminReservationDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = await AdminReservationViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<AdminReservationViewModel>().loadDetail(
      token: token,
      id: widget.reservationId,
    );
  }

  Future<void> _approve() async {
    final l10n = AppLocalizations.of(context)!;
    // optionally ask for admin note
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.approveReservation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.addOptionalNote),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: l10n.approvalExample,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green.shade700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.approve),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final token = await AdminReservationViewModel.getToken();
    if (token == null || !mounted) return;

    final success = await context
        .read<AdminReservationViewModel>()
        .approveReservation(
          token: token,
          id: widget.reservationId,
          adminNote: noteController.text.trim().isEmpty
              ? null
              : noteController.text.trim(),
        );

    if (success && mounted) Navigator.pop(context);
  }

  Future<void> _reject() async {
    final l10n = AppLocalizations.of(context)!;
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.rejectReservation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.rejectionRequired,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: l10n.rejectionExample,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.reject),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.adminNoteRequired),
        ),
      );
      return;
    }

    final token = await AdminReservationViewModel.getToken();
    if (token == null || !mounted) return;

    final success = await context
        .read<AdminReservationViewModel>()
        .rejectReservation(
          token: token,
          id: widget.reservationId,
          adminNote: noteController.text.trim(),
        );

    if (success && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminReservationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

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
        appBar: AppBar(title: Text(l10n.reservation)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final r = viewModel.selectedReservation!;
    final isPending = r.status == 'pending';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: Text(l10n.reservationDetails),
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

            // ── Requester info ───────────────────────────────────────────
            _SectionTitle(l10n.requester),
            _InfoTile(
              icon: Icons.person_outline_rounded,
              label: l10n.name,
              value: r.user?.name ?? l10n.unknown,
            ),
            _InfoTile(
              icon: Icons.badge_outlined,
              label: l10n.role,
              value: r.user?.role ?? l10n.unknown,
            ),
            const SizedBox(height: 16),

            // ── Resource ─────────────────────────────────────────────────
            _SectionTitle(l10n.resource),
            _InfoTile(
              icon: Icons.meeting_room_outlined,
              label: l10n.name,
              value: r.resource.name,
            ),
            if (r.resource.location != null)
              _InfoTile(
                icon: Icons.location_on_outlined,
                label: l10n.location,
                value: r.resource.location!,
              ),
            const SizedBox(height: 16),

            // ── Schedule ─────────────────────────────────────────────────
            _SectionTitle(l10n.schedule),
            _InfoTile(
              icon: Icons.calendar_today_outlined,
              label: l10n.date,
              value: DateFormat(
                'EEEE, dd MMMM yyyy',
              ).format(r.startTime.toLocal()),
            ),
            _InfoTile(
              icon: Icons.access_time_rounded,
              label: l10n.time,
              value:
                  '${DateFormat('HH:mm').format(r.startTime.toLocal())} → '
                  '${DateFormat('HH:mm').format(r.endTime.toLocal())}',
            ),
            const SizedBox(height: 16),

            // ── Request details ──────────────────────────────────────────
            if (r.purpose != null || r.section != null || r.club != null) ...[
              _SectionTitle(l10n.details),
              if (r.purpose != null)
                _InfoTile(
                  icon: Icons.description_outlined,
                  label: l10n.purpose,
                  value: r.purpose!,
                ),
              if (r.section != null)
                _InfoTile(
                  icon: Icons.group_outlined,
                  label: l10n.section,
                  value: r.section!,
                ),
              if (r.club != null)
                _InfoTile(
                  icon: Icons.people_outline,
                  label: l10n.club,
                  value: r.club!,
                ),
              const SizedBox(height: 16),
            ],

            // ── Submitted ────────────────────────────────────────────────
            if (r.createdAt != null)
              Text(
                r.createdAt != null
                    ? l10n.submittedOn(
                        DateFormat(
                          'dd MMM yyyy, HH:mm',
                        ).format(r.createdAt!.toLocal()),
                      )
                    : l10n.submittedUnknown,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
          ],
        ),
      ),

      // ── Approve / Reject buttons (pending only) ──────────────────────────
      bottomNavigationBar: isPending
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: viewModel.isActioning
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.error,
                                ),
                              )
                            : Icon(
                                Icons.close_rounded,
                                color: colorScheme.error,
                              ),
                        label: Text(
                          l10n.reject,
                          style: TextStyle(color: colorScheme.error),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: colorScheme.error),
                        ),
                        onPressed: viewModel.isActioning ? null : _reject,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        icon: viewModel.isActioning
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(l10n.approve),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: viewModel.isActioning ? null : _approve,
                      ),
                    ),
                  ],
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
      'Awaiting approval',
    ),
    'approved': (
      Color(0xFF3B6D11),
      Color(0xFFEAF3DE),
      Icons.check_circle_outline_rounded,
      'Approved',
    ),
    'rejected': (
      Color(0xFFA32D2D),
      Color(0xFFFCEBEB),
      Icons.cancel_outlined,
      'Rejected',
    ),
    'cancelled': (
      Color(0xFF5F5E5A),
      Color(0xFFF1EFE8),
      Icons.block_rounded,
      'Cancelled by user',
    ),
    'completed': (
      Color(0xFF185FA5),
      Color(0xFFE6F1FB),
      Icons.done_all_rounded,
      'Completed',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final icon = cfg?.$3 ?? Icons.info_outline;

    final l10n = AppLocalizations.of(context)!;

    final key = cfg?.$4 ?? 'pending';

    final title = switch (key) {
      'pending' => l10n.statusPending,
      'approved' => l10n.statusApproved,
      'rejected' => l10n.statusRejected,
      'cancelled' => l10n.statusCancelled,
      'completed' => l10n.statusCompleted,
      _ => key,
    };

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
          if (adminNote != null && adminNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              l10n.adminNoteLabel(adminNote!),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: textColor.withValues(alpha: 0.85),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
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
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
