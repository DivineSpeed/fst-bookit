import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/notification/notification_model.dart';
import '../../../data/repositories/notification_repository.dart';

class NotificationViewModel extends ChangeNotifier {
  final NotificationRepository _notificationRepository;

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isMarkingAll = false;
  String? _errorMessage;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool? _filterRead; // null = all, false = unread only, true = read only

  int _currentPage = 1;
  int _totalPages = 1;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isMarkingAll => _isMarkingAll;
  String? get errorMessage => _errorMessage;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool? get filterRead => _filterRead;
  bool get hasMore => _currentPage < _totalPages;
  bool get hasUnread => _unreadCount > 0;

  NotificationViewModel({
    required NotificationRepository notificationRepository,
  }) : _notificationRepository = notificationRepository;

  // ── Public API ─────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Load only the unread count (lightweight call for navbar badge)
  Future<void> loadUnreadCount({required String token}) async {
    try {
      _unreadCount = await _notificationRepository.getUnreadCount(token: token);
      notifyListeners();
    } catch (_) {
      // silently fail - badge will show 0
    }
  }

  Future<void> loadNotifications({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> refresh({required String token}) async {
    await _load(token: token, resetPage: true);
  }

  Future<void> loadMore({required String token}) async {
    if (_isLoadingMore || !hasMore) return;
    await _load(token: token, resetPage: false);
  }

  /// null = all, false = unread, true = read
  Future<void> setFilter(bool? isRead, {required String token}) async {
    if (_filterRead == isRead) return;
    _filterRead = isRead;
    await _load(token: token, resetPage: true);
  }

  /// Mark a single notification as read and update local state immediately.
  Future<void> markAsRead({
    required String token,
    required String id,
  }) async {
    // optimistic update
    _notifications = _notifications.map((n) {
      if (n.id == id && !n.isRead) {
        _unreadCount = (_unreadCount - 1).clamp(0, 999);
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
    notifyListeners();

    try {
      await _notificationRepository.markAsRead(token: token, id: id);
    } catch (_) {
      // rollback on failure — reload
      await _load(token: token, resetPage: true);
    }
  }

  /// Mark all as read.
  Future<void> markAllAsRead({required String token}) async {
    try {
      _isMarkingAll = true;
      notifyListeners();

      await _notificationRepository.markAllAsRead(token: token);

      // update local state
      _notifications = _notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      _unreadCount = 0;
    } catch (e) {
      _errorMessage = 'Failed to mark all as read.';
    } finally {
      _isMarkingAll = false;
      notifyListeners();
    }
  }

  // ── Private ────────────────────────────────────────────────────────────────

  Future<void> _load({required String token, required bool resetPage}) async {
    if (resetPage) {
      _currentPage = 1;
      _isLoading = true;
    } else {
      _currentPage++;
      _isLoadingMore = true;
    }
    _errorMessage = null;
    notifyListeners();

    try {
      final page = await _notificationRepository.getNotifications(
        token: token,
        isRead: _filterRead,
        page: _currentPage,
      );

      if (resetPage) {
        _notifications = page.notifications;
      } else {
        _notifications = [..._notifications, ...page.notifications];
      }
      _totalPages = page.totalPages;
      _unreadCount = page.unreadCount;
    } catch (e) {
      if (!resetPage) _currentPage--;
      _errorMessage = 'Failed to load notifications.';
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  static Future<String?> getToken() async {
    return await FirebaseAuth.instance.currentUser?.getIdToken();
  }
}
