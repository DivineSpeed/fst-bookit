import '../models/notification/notification_model.dart';
import '../services/notification_service.dart';

class NotificationRepository {
  final NotificationService _notificationService;

  NotificationRepository({required NotificationService notificationService})
    : _notificationService = notificationService;

  Future<int> getUnreadCount({required String token}) =>
      _notificationService.getUnreadCount(token: token);

  Future<NotificationsPage> getNotifications({
    required String token,
    bool? isRead,
    int page = 1,
    int limit = 20,
  }) => _notificationService.getNotifications(
    token: token,
    isRead: isRead,
    page: page,
    limit: limit,
  );

  Future<NotificationModel> markAsRead({
    required String token,
    required String id,
  }) => _notificationService.markAsRead(token: token, id: id);

  Future<void> markAllAsRead({required String token}) =>
      _notificationService.markAllAsRead(token: token);
}
