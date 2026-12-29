import 'dart:ui';

import 'package:freezed_annotation/freezed_annotation.dart';

import '../blocked_period/blocked_period_model.dart';
import '../type/resource_type_model.dart';
import '../weekly_schedule/weekly_schedule_model.dart';

part 'resource_model.freezed.dart';
part 'resource_model.g.dart';

/// Availability lifecycle states for a resource.
enum ResourceStatus {
  @JsonValue('available')
  available(
    label: 'Available',
    color: Color(0xFF2E7D32),
    apiValue: 'available',
  ),
  @JsonValue('in_use')
  inUse(
    label: 'In use',
    color: Color(0xFF0D47A1),
    apiValue: 'in_use',
  ),
  @JsonValue('maintenance')
  maintenance(
    label: 'Maintenance',
    color: Color(0xFFEF6C00),
    apiValue: 'maintenance',
  ),
  @JsonValue('retired')
  retired(
    label: 'Retired',
    color: Color(0xFF9E9E9E),
    apiValue: 'retired',
  )
  ;

  const ResourceStatus({
    required this.label,
    required this.color,
    required this.apiValue,
  });

  /// Human-readable display label.
  final String label;

  /// UI color associated with this status.
  final Color color;

  /// Value sent to the backend API.
  final String apiValue;
}

@freezed
abstract class ResourceModel with _$ResourceModel {
  /// Backend and UI representation of a reservable resource.
  const factory ResourceModel({
    /// Backend document identifier. Read from `_id` and excluded from write payloads.
    @JsonKey(name: '_id', includeToJson: false) String? id,

    /// Human-friendly resource name (e.g., "Room B201", "Vehicle #45").
    required String name,

    /// Resource type descriptor. In list responses, may be slim (just id, name, icon).
    /// In detail responses, fully populated with all type fields.
    required ResourceTypeModel resourceType,

    /// Current availability status of the resource.
    @Default(ResourceStatus.available) ResourceStatus status,

    /// Custom field values bound to this resource's type schema.
    /// Keys match field names from the resource type; values are typed according to field type.
    @Default({}) Map<String, dynamic> customFieldValues,

    /// Optional location details (e.g., building/floor).
    String? location,

    /// Optional resource image URL (typically Cloudinary).
    String? image,

    /// Specific calendar date ranges when the resource is blocked.
    @Default([]) List<BlockedPeriodModel> blockedPeriods,

    /// Recurring weekly schedule showing blocked session time slots.
    @Default(WeeklyScheduleModel()) WeeklyScheduleModel weeklySchedule,

    /// Backend timestamp when resource was created.
    required DateTime createdAt,

    /// Backend timestamp when resource was last updated.
    required DateTime updatedAt,
  }) = _ResourceModel;

  /// Deserializes a [ResourceModel] from JSON.
  factory ResourceModel.fromJson(Map<String, Object?> json) =>
      _$ResourceModelFromJson(json);
}
