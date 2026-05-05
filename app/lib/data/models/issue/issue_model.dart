import 'package:freezed_annotation/freezed_annotation.dart';

part 'issue_model.freezed.dart';
part 'issue_model.g.dart';

// ── Converters ────────────────────────────────────────────────────────────────

/// user/reportedBy can be a String (ObjectId) or a populated object.
class _IssueUserConverter
    implements JsonConverter<IssueUserModel?, Object?> {
  const _IssueUserConverter();

  @override
  IssueUserModel? fromJson(Object? json) {
    if (json == null) return null;
    if (json is String) {
      return IssueUserModel(id: json, name: '', email: '', role: '');
    }
    if (json is Map<String, Object?>) {
      return IssueUserModel.fromJson(json);
    }
    return null;
  }

  @override
  Object? toJson(IssueUserModel? user) => user?.id;
}

/// resource can be a String (ObjectId) or a populated object.
class _IssueResourceConverter
    implements JsonConverter<IssueResourceModel?, Object?> {
  const _IssueResourceConverter();

  @override
  IssueResourceModel? fromJson(Object? json) {
    if (json == null) return null;
    if (json is String) {
      return IssueResourceModel(id: json, name: '');
    }
    if (json is Map<String, Object?>) {
      return IssueResourceModel.fromJson(json);
    }
    return null;
  }

  @override
  Object? toJson(IssueResourceModel? resource) => resource?.id;
}

// ── Slim user embed ───────────────────────────────────────────────────────────

@freezed
abstract class IssueUserModel with _$IssueUserModel {
  const factory IssueUserModel({
    @JsonKey(name: '_id') required String id,
    @Default('') String name,
    @Default('') String email,
    @Default('') String role,
  }) = _IssueUserModel;

  factory IssueUserModel.fromJson(Map<String, Object?> json) =>
      _$IssueUserModelFromJson(json);
}

// ── Slim resource embed ───────────────────────────────────────────────────────

@freezed
abstract class IssueResourceModel with _$IssueResourceModel {
  const factory IssueResourceModel({
    @JsonKey(name: '_id') required String id,
    required String name,
    String? location,
    String? image,
  }) = _IssueResourceModel;

  factory IssueResourceModel.fromJson(Map<String, Object?> json) =>
      _$IssueResourceModelFromJson(json);
}

// ── Issue type enum ───────────────────────────────────────────────────────────

enum IssueType {
  @JsonValue('damage')
  damage,
  @JsonValue('malfunction')
  malfunction,
  @JsonValue('conflict')
  conflict,
  @JsonValue('other')
  other;

  String get label {
    switch (this) {
      case IssueType.damage:
        return 'Damage';
      case IssueType.malfunction:
        return 'Malfunction';
      case IssueType.conflict:
        return 'Conflict';
      case IssueType.other:
        return 'Other';
    }
  }

  String get apiValue {
    switch (this) {
      case IssueType.damage:
        return 'damage';
      case IssueType.malfunction:
        return 'malfunction';
      case IssueType.conflict:
        return 'conflict';
      case IssueType.other:
        return 'other';
    }
  }
}

// ── Issue status enum ─────────────────────────────────────────────────────────

enum IssueStatus {
  @JsonValue('open')
  open,
  @JsonValue('in_progress')
  inProgress,
  @JsonValue('resolved')
  resolved,
  @JsonValue('dismissed')
  dismissed;

  String get label {
    switch (this) {
      case IssueStatus.open:
        return 'Open';
      case IssueStatus.inProgress:
        return 'In Progress';
      case IssueStatus.resolved:
        return 'Resolved';
      case IssueStatus.dismissed:
        return 'Dismissed';
    }
  }

  String get apiValue {
    switch (this) {
      case IssueStatus.open:
        return 'open';
      case IssueStatus.inProgress:
        return 'in_progress';
      case IssueStatus.resolved:
        return 'resolved';
      case IssueStatus.dismissed:
        return 'dismissed';
    }
  }
}

// ── Issue model ───────────────────────────────────────────────────────────────

@freezed
abstract class IssueModel with _$IssueModel {
  const factory IssueModel({
    @JsonKey(name: '_id') required String id,
    @_IssueUserConverter() IssueUserModel? reportedBy,
    @_IssueResourceConverter() IssueResourceModel? resource,
    required IssueType type,
    required String description,
    @Default([]) List<String> images,
    @Default(IssueStatus.open) IssueStatus status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _IssueModel;

  factory IssueModel.fromJson(Map<String, Object?> json) =>
      _$IssueModelFromJson(json);
}

// ── Issues page wrapper ───────────────────────────────────────────────────────

class IssuesPage {
  final List<IssueModel> issues;
  final int currentPage;
  final int totalPages;
  final int totalDocs;

  const IssuesPage({
    required this.issues,
    required this.currentPage,
    required this.totalPages,
    required this.totalDocs,
  });

  bool get hasMore => currentPage < totalPages;
}