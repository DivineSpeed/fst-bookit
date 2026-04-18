import 'package:freezed_annotation/freezed_annotation.dart';

part 'resource_type_model.freezed.dart';
part 'resource_type_model.g.dart';

enum CustomFieldType {
  @JsonValue('string')
  string,
  @JsonValue('number')
  number,
  @JsonValue('boolean')
  boolean,
  @JsonValue('enum')
  enumType,
}

@freezed
abstract class ResourceTypeModel with _$ResourceTypeModel {
  const factory ResourceTypeModel({
    @JsonKey(name: '_id') String? id,
    required String name,
    String? description,
    ResourceTypeIconDataModel? icon,
    @Default([]) List<CustomFieldModel> customFields,
  }) = _ResourceTypeModel;

  factory ResourceTypeModel.fromJson(Map<String, Object?> json) =>
      _$ResourceTypeModelFromJson(json);
}

@freezed
abstract class ResourceTypeIconDataModel with _$ResourceTypeIconDataModel {
  const factory ResourceTypeIconDataModel({
    required int codePoint,
    required String fontFamily,
  }) = _ResourceTypeIconDataModel;

  factory ResourceTypeIconDataModel.fromJson(Map<String, Object?> json) =>
      _$ResourceTypeIconDataModelFromJson(json);
}

@freezed
abstract class CustomFieldModel with _$CustomFieldModel {
  const factory CustomFieldModel({
    required String fieldName,
    required String label,
    required CustomFieldType fieldType,
    required bool required,
    @Default([]) List<String> enumValues,
    Object? defaultValue,
  }) = _CustomFieldModel;

  factory CustomFieldModel.fromJson(Map<String, Object?> json) =>
      _$CustomFieldModelFromJson(json);
}
