import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/notification/notification_model.dart';
import '../../../config/app_config.dart';

class NotificationService {
  final String _baseUrl = AppConfig.apiBaseUrl;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  // ── Get unread count ──────────────────────────────────────────────────────

  /// GET /api/notifications/unread-count
  Future<int> getUnreadCount({required String token}) async {
    final uri = Uri.parse('$_baseUrl/notifications/unread-count');
    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to get unread count');
    }

    return body['data'] as int? ?? 0;
  }

  // ── Get notifications ───────────────────────────────────────────────────────

  /// GET /api/notifications?page=N&limit=20
  Future<NotificationsPage> getNotifications({
    required String token,
    bool? isRead,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'sort': '-createdAt',
      'page': '$page',
      'limit': '$limit',
    };
    if (isRead != null) params['isRead'] = '$isRead';

    final uri = Uri.parse(
      '$_baseUrl/notifications',
    ).replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load notifications');
    }

    final data = (body['data'] as List)
        .map((e) => _parseNotification(e as Map<String, dynamic>))
        .toList();

    final pagination = body['pagination'] as Map<String, dynamic>;

    return NotificationsPage(
      notifications: data,
      currentPage: pagination['page'] as int,
      totalPages: pagination['totalPages'] as int,
      totalDocs: pagination['totalDocs'] as int,
      unreadCount: body['unreadCount'] as int? ?? 0,
    );
  }

  // ── Mark single as read ────────────────────────────────────────────────────

  /// PATCH /api/notifications/:id/read
  Future<NotificationModel> markAsRead({
    required String token,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/notifications/$id/read');
    final response = await http.patch(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to mark notification as read');
    }
    return _parseNotification(body['data'] as Map<String, dynamic>);
  }

  // ── Mark all as read ───────────────────────────────────────────────────────

  /// PATCH /api/notifications/read-all
  Future<void> markAllAsRead({required String token}) async {
    final uri = Uri.parse('$_baseUrl/notifications/read-all');
    final response = await http.patch(uri, headers: _headers(token));
    final body = jsonDecode(response.body);

    if (response.statusCode != 200 || body['success'] != true) {
      throw Exception(
        body['message'] ?? 'Failed to mark all notifications as read',
      );
    }
  }

  // ── Manual parser (avoid Freezed issues with nested objects) ───────────────

  NotificationModel _parseNotification(Map<String, dynamic> json) {
    NotificationReservationModel? related;
    final relatedRaw = json['relatedReservation'];
    if (relatedRaw is Map<String, dynamic>) {
      related = NotificationReservationModel(
        id: relatedRaw['_id'] as String? ?? '',
        startTime: relatedRaw['startTime'] as String?,
        endTime: relatedRaw['endTime'] as String?,
        status: relatedRaw['status'] as String?,
      );
    }

    return NotificationModel(
      id: json['_id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: json['type'] as String,
      isRead: json['isRead'] as bool? ?? false,
      relatedReservation: related,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }
}

// ── Page wrapper ──────────────────────────────────────────────────────────────

class NotificationsPage {
  final List<NotificationModel> notifications;
  final int currentPage;
  final int totalPages;
  final int totalDocs;
  final int unreadCount;

  const NotificationsPage({
    required this.notifications,
    required this.currentPage,
    required this.totalPages,
    required this.totalDocs,
    required this.unreadCount,
  });

  bool get hasMore => currentPage < totalPages;
}
