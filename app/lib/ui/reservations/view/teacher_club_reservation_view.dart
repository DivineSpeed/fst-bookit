import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/reservation/reservation_model.dart';
import '../view_model/teacher_club_reservation_view_model.dart';
import 'reservation_detail_view.dart';

/// Main reservations screen for teachers and clubs.
///
/// Shows the user's reservations sorted by most recent first.
/// The just-created reservation (if any) is pinned at the top with a highlight.
class TeacherClubReservationView extends StatefulWidget {
  const TeacherClubReservationView({super.key});

  @override
  State<TeacherClubReservationView> createState() =>
      _TeacherClubReservationViewState();
}

class _TeacherClubReservationViewState
    extends State<TeacherClubReservationView> {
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
    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<TeacherClubReservationViewModel>().loadReservations(
          token: token,
        );
  }

  Future<void> _refresh() async {
    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<TeacherClubReservationViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await TeacherClubReservationViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<TeacherClubReservationViewModel>().loadMore(token: token);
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

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeacherClubReservationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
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
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearError();
      });
    }

    // surface success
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
        // ── Search bar ───────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (q) async {
              final token =
                  await TeacherClubReservationViewModel.getToken();
              if (token == null || !mounted) return;
              context
                  .read<TeacherClubReservationViewModel>()
                  .onSearchChanged(q, token: token);
            },
            decoration: InputDecoration(
              hintText: l10n.searchByResourceName,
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
                            await TeacherClubReservationViewModel.getToken();
                        if (token == null || !mounted) return;
                        context
                            .read<TeacherClubReservationViewModel>()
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
                  final token =
                      await TeacherClubReservationViewModel.getToken();
                  if (token == null || !mounted) return;
                  context
                      .read<TeacherClubReservationViewModel>()
                      .selectStatus(value, token: token);
                },
                selectedColor: colorScheme.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              );
            },
          ),
        ),

        // ── List ─────────────────────────────────────────────────────────────
        Expanded(
          child: _ReservationList(
            viewModel: viewModel,
            scrollController: _scrollController,
            onRefresh: _refresh,
          ),
        ),
      ],
    );
  }
}

// ── Reservation list ──────────────────────────────────────────────────────────

class _ReservationList extends StatelessWidget {
  final TeacherClubReservationViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;

  const _ReservationList({
    required this.viewModel,
    required this.scrollController,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.noReservations,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.45),
                  ),
            ),
          ],
        ),
      );
    }

    final justCreatedId = viewModel.justCreated?.id;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: viewModel.reservations.length +
            (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.reservations.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final reservation = viewModel.reservations[index];
          final isNew = reservation.id == justCreatedId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReservationCard(
              reservation: reservation,
              isHighlighted: isNew,
            ),
          );
        },
      ),
    );
  }
}

// ── Reservation card ──────────────────────────────────────────────────────────

class _ReservationCard extends StatelessWidget {
  final ReservationModel reservation;
  final bool isHighlighted;

  const _ReservationCard({
    required this.reservation,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value:
                  context.read<TeacherClubReservationViewModel>(),
              child: ReservationDetailView(
                reservationId: reservation.id,
              ),
            ),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: isHighlighted
              ? colorScheme.primaryContainer.withValues(alpha: 0.35)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted
                ? colorScheme.primary.withValues(alpha: 0.5)
                : colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: isHighlighted ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: resource name + status ─────────────────────────
              Row(
                children: [
                  if (isHighlighted) ...[
                    Icon(
                      Icons.fiber_new_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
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
              const SizedBox(height: 8),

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
                  const SizedBox(width: 12),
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

              // ── Purpose ─────────────────────────────────────────────────
              if (reservation.purpose != null &&
                  reservation.purpose!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  reservation.purpose!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              // ── Admin note (if rejected) ────────────────────────────────
              if (reservation.status == 'rejected' &&
                  reservation.adminNote != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 13,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          reservation.adminNote!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ),
      ),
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
    AppLocalizations.of(context)!.statusPending
  ),
  'approved': (
    const Color(0xFF3B6D11),
    const Color(0xFFEAF3DE),
    AppLocalizations.of(context)!.statusApproved
  ),
  'rejected': (
    const Color(0xFFA32D2D),
    const Color(0xFFFCEBEB),
    AppLocalizations.of(context)!.statusRejected
  ),
  'cancelled': (
    const Color(0xFF5F5E5A),
    const Color(0xFFF1EFE8),
    AppLocalizations.of(context)!.statusCancelled
  ),
  'completed': (
    const Color(0xFF185FA5),
    const Color(0xFFE6F1FB),
    AppLocalizations.of(context)!.statusCompleted
  ),
};

  @override
  Widget build(BuildContext context) {
    final cfg = _config(context)[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final label = cfg?.$3 ?? status;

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