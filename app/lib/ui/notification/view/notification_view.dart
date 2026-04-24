import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/notification/notification_model.dart';
import '../view_model/notification_view_model.dart';

/// Full-screen notifications list.
///
/// Features:
/// - Unread/All/Read filter chips
/// - "Mark all as read" button
/// - Each notification auto-marked as read on tap
/// - Relative timestamps ("2 min ago", "Yesterday"…)
/// - Type-aware icons and colors
/// - Infinite scroll pagination
/// - Pull-to-refresh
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
    final viewModel = context.watch<NotificationViewModel>();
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

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: Row(
          children: [
            const Text('Notifications',style: TextStyle(fontSize: 21),),
            if (viewModel.unreadCount > 0) ...[
              const SizedBox(width: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical:2 ),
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
                : TextButton(
                    onPressed: _markAllAsRead,
                    child: const Text('Mark all read'),
                  ),
        ],
      ),
      body: Column(
        children: [
          // ── Filter chips ───────────────────────────────────────────────────
          _FilterChips(viewModel: viewModel),
          const SizedBox(height: 4),

          // ── List ────────────────────────────────────────────────────────────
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
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (value, label) = _filters[index];
          final isSelected = viewModel.filterRead == value;
          return FilterChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) async {
              final token = await NotificationViewModel.getToken();
              if (token == null) return;
              context.read<NotificationViewModel>().setFilter(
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
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 12),
            Text(
              'No notifications',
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
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
        itemCount:
            viewModel.notifications.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.notifications.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final notification = viewModel.notifications[index];
          return _NotificationTile(notification: notification);
        },
      ),
    );
  }
}

// ── Notification tile ─────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  const _NotificationTile({required this.notification});

  // ── Type config : (icon, color) ───────────────────────────────────────────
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

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt.toLocal());

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return DateFormat('dd MMM').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final cfg = _typeConfig[notification.type];
    final icon = cfg?.$1 ?? Icons.notifications_outlined;
    final iconColor = cfg?.$2 ?? colorScheme.primary;

    return InkWell(
      onTap: () async {
        if (!notification.isRead) {
          final token = await NotificationViewModel.getToken();
          if (token == null) return;
          if (context.mounted) {
            context.read<NotificationViewModel>().markAsRead(
              token: token,
              id: notification.id,
            );
          }
        }
        // TODO: navigate to related reservation detail if relatedReservation != null
      },
      child: Container(
        color: notification.isRead
            ? Colors.transparent
            : colorScheme.primaryContainer.withValues(alpha: 0.08),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Icon container ─────────────────────────────────────────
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

            // ── Content ────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                      const SizedBox(width: 8),
                      // unread dot
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.message,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _relativeTime(notification.createdAt),
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
