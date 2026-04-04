import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'resource_type_model.freezed.dart';
part 'resource_type_model.g.dart';

/// Converts {codePoint, fontFamily} ↔ IconData
class _IconDataConverter implements JsonConverter<IconData?, Map<String, dynamic>?> {
  const _IconDataConverter();

  @override
  IconData? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final codePoint = json['codePoint'];
    if (codePoint == null) return null;
    return IconData(
      (codePoint as num).toInt(),
      fontFamily: json['fontFamily'] as String?,
    );
  }

  @override
  Map<String, dynamic>? toJson(IconData? icon) {
    if (icon == null) return null;
    return {
      'codePoint': icon.codePoint,
      'fontFamily': icon.fontFamily,
    };
  }
}

@freezed
abstract class ResourceTypeModel with _$ResourceTypeModel {
  const factory ResourceTypeModel({
    @JsonKey(name: '_id') required String id,
    required String name,
    String? description,
    @_IconDataConverter() IconData? icon,   // ← objet converti en IconData
    @Default([]) List<CustomFieldModel> customFields,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _ResourceTypeModel;

  factory ResourceTypeModel.fromJson(Map<String, dynamic> json) =>
      _$ResourceTypeModelFromJson(json);
}

@freezed
abstract class CustomFieldModel with _$CustomFieldModel {
  const factory CustomFieldModel({
    required String fieldName,
    required String label,
    required String fieldType,
    @Default(false) bool required,
    @Default([]) List<String> enumValues,
    dynamic defaultValue,
  }) = _CustomFieldModel;

  factory CustomFieldModel.fromJson(Map<String, dynamic> json) =>
      _$CustomFieldModelFromJson(json);
}