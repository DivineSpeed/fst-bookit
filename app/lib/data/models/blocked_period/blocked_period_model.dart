import 'package:freezed_annotation/freezed_annotation.dart';

part 'blocked_period_model.freezed.dart';
part 'blocked_period_model.g.dart';

/// Represents a single continuous block of time when a resource is unavailable.
///
/// For single-day blocks, [startDate] and [endDate] are the same date.
/// Times are always at midnight UTC (00:00:00.000Z).
@freezed
abstract class BlockedPeriodModel with _$BlockedPeriodModel {
  const factory BlockedPeriodModel({
    /// Start of the blocked period (inclusive, at midnight UTC).
    required DateTime startDate,

    /// End of the blocked period (inclusive, at midnight UTC).
    required DateTime endDate,
  }) = _BlockedPeriodModel;

  /// Deserializes a [BlockedPeriodModel] from JSON.
  factory BlockedPeriodModel.fromJson(Map<String, Object?> json) =>
      _$BlockedPeriodModelFromJson(json);
}
