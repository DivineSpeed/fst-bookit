import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_model.freezed.dart';
part 'notification_model.g.dart';

// ── Slim reservation embed inside notification ─────────────────────────────────

@freezed
abstract class NotificationReservationModel
    with _$NotificationReservationModel {
  const factory NotificationReservationModel({
    @JsonKey(name: '_id') required String id,
    String? startTime,
    String? endTime,
    String? status,
  }) = _NotificationReservationModel;

  factory NotificationReservationModel.fromJson(Map<String, Object?> json) =>
      _$NotificationReservationModelFromJson(json);
}

// ── Notification ──────────────────────────────────────────────────────────────

@freezed
abstract class NotificationModel with _$NotificationModel {
  const factory NotificationModel({
    @JsonKey(name: '_id') required String id,
    required String title,
    required String message,
    required String type, // reservation_confirmed | reservation_rejected | reminder | issue_update
    @Default(false) bool isRead,
    NotificationReservationModel? relatedReservation,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _NotificationModel;

  factory NotificationModel.fromJson(Map<String, Object?> json) =>
      _$NotificationModelFromJson(json);
}