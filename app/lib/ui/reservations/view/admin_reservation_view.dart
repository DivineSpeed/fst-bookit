import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../view_model/admin_reservation_view_model.dart';
import 'admin_reservation_detail_view.dart';

/// Admin reservation management screen.
///
/// Shows ALL reservations from all users.
/// Admin can filter by status, search by user/resource name,
/// and tap any reservation to approve or reject it.
class AdminReservationView extends StatefulWidget {
  const AdminReservationView({super.key});

  @override
  State<AdminReservationView> createState() => _AdminReservationViewState();
}

class _AdminReservationViewState extends State<AdminReservationView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final token = await AdminReservationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<AdminReservationViewModel>().loadReservations(token: token);
  }

  Future<void> _refresh() async {
    final token = await AdminReservationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<AdminReservationViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await AdminReservationViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<AdminReservationViewModel>().loadMore(token: token);
    }
  }

  List<(String?, String)> get _statuses => [
    (null, AppLocalizations.of(context)!.all),
    ('pending', AppLocalizations.of(context)!.pending),
    ('approved', AppLocalizations.of(context)!.approved),
    ('rejected', AppLocalizations.of(context)!.rejected),
    ('cancelled', AppLocalizations.of(context)!.cancelled),
    ('completed', AppLocalizations.of(context)!.completed),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewModel = context.watch<AdminReservationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    // surface errors
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearError();
      });
    }

    final success = viewModel.successMessage;
    if (success != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 8),
                Text(success),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearSuccess();
      });
    }

    return Column(
      children: [
        // ── Pending badge summary ─────────────────────────────────────────
        if (viewModel.pendingCount > 0)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAEEDA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFF854F0B),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.awaitingApprovalCount(viewModel.pendingCount),
                  style: const TextStyle(
                    color: Color(0xFF854F0B),
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

        // ── Search bar ───────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (q) async {
              final token = await AdminReservationViewModel.getToken();
              if (token == null || !mounted) return;
              context.read<AdminReservationViewModel>().onSearchChanged(
                q,
                token: token,
              );
            },
            decoration: InputDecoration(
              hintText: l10n.searchReservation,
              prefixIcon: Icon(
                Icons.search,
                color: colorScheme.onSurfaceVariant,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () async {
                        _searchController.clear();
                        final token =
                            await AdminReservationViewModel.getToken();
                        if (token == null || !mounted) return;
                        context
                            .read<AdminReservationViewModel>()
                            .onSearchChanged('', token: token);
                      },
                    )
                  : null,
              filled: true,
              fillColor: colorScheme.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),

        // ── Status filter chips ──────────────────────────────────────────────
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _statuses.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (value, label) = _statuses[index];
              final isSelected = viewModel.selectedStatus == value;

              return FilterChip(
                label: Text(label),
                selected: isSelected,
                onSelected: (_) async {
                  final token = await AdminReservationViewModel.getToken();
                  if (token == null || !mounted) return;
                  context.read<AdminReservationViewModel>().selectStatus(
                    value,
                    token: token,
                  );
                },
                selectedColor: colorScheme.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              );
            },
          ),
        ),

        // ── List ─────────────────────────────────────────────────────────────
        Expanded(
          child: _AdminReservationList(
            viewModel: viewModel,
            scrollController: _scrollController,
            onRefresh: _refresh,
          ),
        ),
      ],
    );
  }
}

// ── List ──────────────────────────────────────────────────────────────────────

class _AdminReservationList extends StatelessWidget {
  final AdminReservationViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;

  const _AdminReservationList({
    required this.viewModel,
    required this.scrollController,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (viewModel.isLoadingList) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 48,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No reservations found',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount:
            viewModel.reservations.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.reservations.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _AdminReservationCard(
              reservation: viewModel.reservations[index],
            ),
          );
        },
      ),
    );
  }
}

// ── Admin reservation card ────────────────────────────────────────────────────

class _AdminReservationCard extends StatelessWidget {
  final ReservationModel reservation;

  const _AdminReservationCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isPending = reservation.status == 'pending';
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<AdminReservationViewModel>(),
              child: AdminReservationDetailView(
                reservationId: reservation.id,
              ),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPending
                ? const Color(0xFF854F0B).withValues(alpha: 0.4)
                : colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: isPending ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Resource + status ───────────────────────────────────────
              Row(
                children: [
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
                  _StatusBadge(status: reservation.status),
                ],
              ),
              const SizedBox(height: 6),

              // ── User ────────────────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 13,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    reservation.user != null
                        ? '${reservation.user!.name} · ${reservation.user!.role}'
                        : 'Unknown user',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // ── Date + time ─────────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('EEE dd MMM yyyy').format(
                      reservation.startTime.toLocal(),
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${DateFormat('HH:mm').format(reservation.startTime.toLocal())} – '
                    '${DateFormat('HH:mm').format(reservation.endTime.toLocal())}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),

              // ── Quick approve/reject for pending ────────────────────────
              if (isPending) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.close, size: 16),
                        label: Text(l10n.reject),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          side: BorderSide(color: colorScheme.error),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                        onPressed: () => _showRejectDialog(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(l10n.approve),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                        onPressed: () => _approve(context),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _approve(BuildContext context) async {
    final token = await AdminReservationViewModel.getToken();
    if (token == null || !context.mounted) return;
    context.read<AdminReservationViewModel>().approveReservation(
      token: token,
      id: reservation.id,
    );
  }

  Future<void> _showRejectDialog(BuildContext context) async {
    final noteController = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.rejectReservation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.rejectReasonRequired),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: l10n.rejectExampleShort,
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

    if (confirmed != true || !context.mounted) return;
    if (noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.adminNoteRequired)),
      );
      return;
    }

    final token = await AdminReservationViewModel.getToken();
    if (token == null || !context.mounted) return;
    context.read<AdminReservationViewModel>().rejectReservation(
      token: token,
      id: reservation.id,
      adminNote: noteController.text.trim(),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  Map<String, (Color, Color, String)> _config(BuildContext context) => {
    'pending': (
      const Color(0xFF854F0B),
      const Color(0xFFFAEEDA),
      AppLocalizations.of(context)!.statusPending,
    ),
    'approved': (
      const Color(0xFF3B6D11),
      const Color(0xFFEAF3DE),
      AppLocalizations.of(context)!.statusApproved,
    ),
    'rejected': (
      const Color(0xFFA32D2D),
      const Color(0xFFFCEBEB),
      AppLocalizations.of(context)!.statusRejected,
    ),
    'cancelled': (
      const Color(0xFF5F5E5A),
      const Color(0xFFF1EFE8),
      AppLocalizations.of(context)!.statusCancelled,
    ),
    'completed': (
      const Color(0xFF185FA5),
      const Color(0xFFE6F1FB),
      AppLocalizations.of(context)!.statusCompleted,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _config(context)[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;

    final l10n = AppLocalizations.of(context)!;

    final key = cfg?.$3 ?? status;

    final label = switch (key) {
      'pending' => l10n.pending,
      'approved' => l10n.approved,
      'rejected' => l10n.rejected,
      'cancelled' => l10n.cancelled,
      'completed' => l10n.completed,
      _ => key,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
