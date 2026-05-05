import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/notification/notification_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../reservations/view/reservation_detail_view.dart';
import '../../reservations/view_model/teacher_club_reservation_view_model.dart';
import '../view_model/notification_view_model.dart';

/// Full-screen notifications list.
///
/// Navigation on tap:
/// - reservation_confirmed / reservation_rejected / reminder
///   → [ReservationDetailView] using [relatedReservation.id]
/// - issue_update → no navigation (no relatedIssue in model), tile is
///   still tappable to mark as read but shows no "View details" hint.
///
/// Per-item mark-as-read button on the right of every unread tile.
class NotificationView extends StatefulWidget {
  const NotificationView({super.key});

  @override
  State<NotificationView> createState() => _NotificationViewState();
}

class _NotificationViewState extends State<NotificationView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final token = await NotificationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<NotificationViewModel>().loadNotifications(token: token);
  }

  Future<void> _refresh() async {
    final token = await NotificationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<NotificationViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await NotificationViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<NotificationViewModel>().loadMore(token: token);
    }
  }

  Future<void> _markAllAsRead() async {
    final token = await NotificationViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<NotificationViewModel>().markAllAsRead(token: token);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewModel = context.watch<NotificationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ));
        viewModel.clearError();
      });
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: Row(
          children: [
            Text(l10n.notificationsTitle,
                style: const TextStyle(fontSize: 21)),
            if (viewModel.unreadCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.error,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${viewModel.unreadCount}',
                  style: TextStyle(
                    color: colorScheme.onError,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        centerTitle: false,
        actions: [
          if (viewModel.hasUnread)
            viewModel.isMarkingAll
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    onPressed: _markAllAsRead,
                    icon: const Icon(Icons.done_all),
                    tooltip: l10n.markAllAsRead,
                  ),
        ],
      ),
      body: Column(
        children: [
          _FilterChips(viewModel: viewModel),
          const SizedBox(height: 4),
          Expanded(
            child: _NotificationList(
              viewModel: viewModel,
              scrollController: _scrollController,
              onRefresh: _refresh,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter chips ──────────────────────────────────────────────────────────────

class _FilterChips extends StatelessWidget {
  final NotificationViewModel viewModel;
  const _FilterChips({required this.viewModel});

  static const _filters = <(bool?, String)>[
    (null, 'All'),
    (false, 'Unread'),
    (true, 'Read'),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (filterValue, key) = _filters[index];
          final isSelected = viewModel.filterRead == filterValue;
          final label = switch (key) {
            'All' => l10n.filterAll,
            'Unread' => l10n.filterUnread,
            'Read' => l10n.filterRead,
            _ => key,
          };
          return FilterChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) async {
              final token = await NotificationViewModel.getToken();
              if (token == null) return;
              context
                  .read<NotificationViewModel>()
                  .setFilter(filterValue, token: token);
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
    );
  }
}

// ── Notification list ─────────────────────────────────────────────────────────

class _NotificationList extends StatelessWidget {
  final NotificationViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;

  const _NotificationList({
    required this.viewModel,
    required this.scrollController,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 56,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.25),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.noNotifications,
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

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
        itemCount: viewModel.notifications.length +
            (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.notifications.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _NotificationTile(
              notification: viewModel.notifications[index]);
        },
      ),
    );
  }
}

// ── Notification tile ─────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  const _NotificationTile({required this.notification});

  // ── Type config ───────────────────────────────────────────────────────────
  static const _typeConfig = {
    'reservation_confirmed': (
      Icons.check_circle_outline_rounded,
      Color(0xFF3B6D11),
    ),
    'reservation_rejected': (
      Icons.cancel_outlined,
      Color(0xFFA32D2D),
    ),
    'reminder': (
      Icons.access_time_rounded,
      Color(0xFF185FA5),
    ),
    'issue_update': (
      Icons.build_circle_outlined,
      Color(0xFF854F0B),
    ),
  };

  // ── Navigation helpers ────────────────────────────────────────────────────

  /// Returns the reservation id to navigate to, or null if not applicable.
  String? get _reservationId => notification.relatedReservation?.id;

  /// Only reservation-related types can navigate (issue_update has no linked
  /// entity in the current model).
  bool get _canNavigate =>
      notification.type != 'issue_update' &&
      _reservationId != null &&
      _reservationId!.isNotEmpty;

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return DateFormat('dd MMM').format(dt.toLocal());
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _markRead(BuildContext context) async {
    if (notification.isRead) return;
    final token = await NotificationViewModel.getToken();
    if (token == null || !context.mounted) return;
    context.read<NotificationViewModel>().markAsRead(
          token: token,
          id: notification.id,
        );
  }

  Future<void> _onTap(BuildContext context) async {
    // Always mark as read when tapping.
    await _markRead(context);

    if (!_canNavigate || !context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<TeacherClubReservationViewModel>(),
          child: ReservationDetailView(reservationId: _reservationId!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final cfg = _typeConfig[notification.type];
    final icon = cfg?.$1 ?? Icons.notifications_outlined;
    final iconColor = cfg?.$2 ?? colorScheme.primary;

    return Column(
      children: [
        InkWell(
          onTap: () => _onTap(context),
          child: Container(
            color: notification.isRead
                ? Colors.transparent
                : colorScheme.primaryContainer.withValues(alpha: 0.08),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Type icon ────────────────────────────────────────────
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 12),

                // ── Text ─────────────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + unread dot
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: notification.isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!notification.isRead) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),

                      // Message
                      Text(
                        notification.message,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface
                              .withValues(alpha: 0.65),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      // Timestamp + "View detail" hint
                      Row(
                        children: [
                          Text(
                            _relativeTime(notification.createdAt),
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          if (_canNavigate) ...[
                            const SizedBox(width: 6),
                            Text(
                              '· View reservation',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Mark-as-read button ───────────────────────────────────
                // Fixed 36×36 space so all tiles stay aligned.
                const SizedBox(width: 8),
                SizedBox(
                  width: 36,
                  height: 36,
                  child: notification.isRead
                      // Read → faint static checkmark
                      ? Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: colorScheme.onSurface
                                .withValues(alpha: 0.25),
                          ),
                        )
                      // Unread → tappable button
                      : Tooltip(
                          message: 'Mark as read',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _markRead(context),
                            child: Center(
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                size: 22,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        // Thin divider between tiles
        Divider(
          height: 1,
          indent: 72, // aligns with text, after the icon
          endIndent: 16,
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}