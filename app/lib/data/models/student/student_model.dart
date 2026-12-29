import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_model.freezed.dart';
part 'student_model.g.dart';

@freezed
abstract class Student with _$Student {
  /// Student entity returned by student API endpoints.
  const factory Student({
    /// Backend document identifier read from `_id`.
    @JsonKey(name: '_id') required String id,
    required String name,
    required String email,
    required String section,
    String? club,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Student;

  factory Student.fromJson(Map<String, dynamic> json) =>
      _$StudentFromJson(json);
}

/// Per-row upload validation error returned by CSV upload endpoint.
class StudentUploadError {
  const StudentUploadError({required this.row, required this.error});

  final int row;
  final String error;

  factory StudentUploadError.fromJson(Map<String, dynamic> json) {
    return StudentUploadError(
      row: json['row'] is num ? (json['row'] as num).toInt() : 0,
      error: (json['error'] ?? '').toString(),
    );
  }
}

/// Aggregate upload summary returned by CSV upload endpoint.
class StudentUploadSummary {
  const StudentUploadSummary({
    required this.total,
    required this.inserted,
    required this.updated,
    required this.failed,
  });

  final int total;
  final int inserted;
  final int updated;
  final int failed;

  factory StudentUploadSummary.fromJson(Map<String, dynamic> json) {
    int readInt(String key) {
      final value = json[key];
      return value is num ? value.toInt() : 0;
    }

    return StudentUploadSummary(
      total: readInt('total'),
      inserted: readInt('inserted'),
      updated: readInt('updated'),
      failed: readInt('failed'),
    );
  }
}

/// Result payload for student CSV upload endpoint.
class StudentUploadResult {
  const StudentUploadResult({
    required this.success,
    required this.summary,
    required this.errors,
    required this.message,
  });

  final bool success;
  final StudentUploadSummary summary;
  final List<StudentUploadError> errors;
  final String message;
}
