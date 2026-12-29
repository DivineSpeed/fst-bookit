import 'package:freezed_annotation/freezed_annotation.dart';

part 'weekly_schedule_model.freezed.dart';
part 'weekly_schedule_model.g.dart';

/// Per-day arrays of availability indicators for a recurring weekly schedule.
///
/// Each array element corresponds to a session time slot. `0` indicates available,
/// `1` indicates blocked/unavailable for that session on that day.
///
/// Empty arrays indicate the day is fully available (no predefined sessions).
@freezed
abstract class WeeklyScheduleModel with _$WeeklyScheduleModel {
  const factory WeeklyScheduleModel({
    /// Availability for Monday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> monday,

    /// Availability for Tuesday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> tuesday,

    /// Availability for Wednesday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> wednesday,

    /// Availability for Thursday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> thursday,

    /// Availability for Friday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> friday,

    /// Availability for Saturday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> saturday,

    /// Availability for Sunday sessions. 0 = available, 1 = blocked.
    @Default([]) List<int> sunday,
  }) = _WeeklyScheduleModel;

  /// Deserializes a [WeeklyScheduleModel] from JSON.
  factory WeeklyScheduleModel.fromJson(Map<String, Object?> json) =>
      _$WeeklyScheduleModelFromJson(json);
}
