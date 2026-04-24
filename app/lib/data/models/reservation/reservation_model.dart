import 'package:freezed_annotation/freezed_annotation.dart';

part 'reservation_model.freezed.dart';
part 'reservation_model.g.dart';

// ── Converter : user peut être un String (ObjectId) ou un objet populé ────────

class _UserConverter implements JsonConverter<ReservationUserModel?, Object?> {
  const _UserConverter();

  @override
  ReservationUserModel? fromJson(Object? json) {
    if (json == null) return null;
    if (json is String) {
      // GET /my renvoie juste l'ObjectId — on crée un modèle minimal
      return ReservationUserModel(
        id: json,
        name: '',
        email: '',
        role: '',
      );
    }
    if (json is Map<String, Object?>) {
      return ReservationUserModel.fromJson(json);
    }
    return null;
  }

  @override
  Object? toJson(ReservationUserModel? user) => user?.id;
}

// ── Converter : resourceType peut être un String ou un objet ─────────────────

class _StringOrObjectConverter implements JsonConverter<String?, Object?> {
  const _StringOrObjectConverter();

  @override
  String? fromJson(Object? json) {
    if (json == null) return null;
    if (json is String) return json;
    if (json is Map<String, Object?>) {
      return json['_id'] as String?;
    }
    return null;
  }

  @override
  Object? toJson(String? value) => value;
}

// ── Slim User embed ───────────────────────────────────────────────────────────

@freezed
abstract class ReservationUserModel with _$ReservationUserModel {
  const factory ReservationUserModel({
    @JsonKey(name: '_id') required String id,
    @Default('') String name,
    @Default('') String email,
    @Default('') String role,
  }) = _ReservationUserModel;

  factory ReservationUserModel.fromJson(Map<String, Object?> json) =>
      _$ReservationUserModelFromJson(json);
}

// ── Slim Resource embed ───────────────────────────────────────────────────────

@freezed
abstract class ReservationResourceModel with _$ReservationResourceModel {
  const factory ReservationResourceModel({
    @JsonKey(name: '_id') required String id,
    required String name,
    String? location,
    String? image,
    // resourceType peut être un ObjectId string ou un objet populé → on garde juste l'id
    @_StringOrObjectConverter()
    @JsonKey(name: 'resourceType')
    String? resourceTypeId,
  }) = _ReservationResourceModel;

  factory ReservationResourceModel.fromJson(Map<String, Object?> json) =>
      _$ReservationResourceModelFromJson(json);
}

// ── Reservation ───────────────────────────────────────────────────────────────

@freezed
abstract class ReservationModel with _$ReservationModel {
  const factory ReservationModel({
    @JsonKey(name: '_id') required String id,
    required String status,
    required DateTime startTime,
    required DateTime endTime,
    required ReservationResourceModel resource,
    // user peut être un ObjectId string (GET /my) ou un objet (GET /:id, GET / admin)
    @_UserConverter() ReservationUserModel? user,
    String? purpose,
    String? section,
    String? club,
    String? adminNote,
    DateTime? createdAt,
    DateTime? updatedAt,
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(false)
    bool isRecurring,
  }) = _ReservationModel;

  factory ReservationModel.fromJson(Map<String, Object?> json) =>
      _$ReservationModelFromJson(json);
}
