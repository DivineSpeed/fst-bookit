import 'package:freezed_annotation/freezed_annotation.dart';

part 'resource_type_model.freezed.dart';
part 'resource_type_model.g.dart';

/// Supported data types for dynamic custom fields in a resource type.
enum CustomFieldType {
  @JsonValue('string')
  string(label: 'string', defaultValueHint: 'e.g. Meeting Room A'),
  @JsonValue('number')
  number(label: 'number', defaultValueHint: 'e.g. 12 or 12.5'),
  @JsonValue('boolean')
  boolean(label: 'boolean', defaultValueHint: 'true or false'),
  @JsonValue('enum')
  enumType(label: 'enum', defaultValueHint: 'Must match one enum value')
  ;

  const CustomFieldType({required this.label, required this.defaultValueHint});

  /// Display label for the field type.
  final String label;

  /// Hint text shown in the default value input.
  final String defaultValueHint;

  /// Validates a default value string for this field type.
  /// Returns an error message or null if valid.
  String? validateDefaultValue(
    String value, {
    List<String> enumValues = const [],
  }) {
    if (value.isEmpty) return null;

    switch (this) {
      case CustomFieldType.string:
        return null;
      case CustomFieldType.number:
        return num.tryParse(value) == null ? 'Enter a valid number' : null;
      case CustomFieldType.boolean:
        final lower = value.toLowerCase();
        return lower == 'true' || lower == 'false' ? null : 'Use true or false';
      case CustomFieldType.enumType:
        return enumValues.contains(value)
            ? null
            : 'Default must be one of enum values';
    }
  }

  /// Parses a raw string into the appropriate typed value.
  Object? parseDefaultValue(String rawValue) {
    if (rawValue.isEmpty) return null;

    switch (this) {
      case CustomFieldType.string:
      case CustomFieldType.enumType:
        return rawValue;
      case CustomFieldType.number:
        return num.parse(rawValue);
      case CustomFieldType.boolean:
        return rawValue.toLowerCase() == 'true';
    }
  }
}

@freezed
abstract class ResourceTypeModel with _$ResourceTypeModel {
  /// Backend and UI representation of a resource type definition.
  const factory ResourceTypeModel({
    /// Backend document identifier. Read from `_id` and excluded from write payloads.
    @JsonKey(name: '_id', includeToJson: false) String? id,

    /// Human-friendly resource type name (for example, `Room` or `Vehicle`).
    required String name,

    /// Description displayed to users for this type.
    required String description,

    /// Icon metadata used to render the type icon in the UI.
    required ResourceTypeIconDataModel icon,

    /// User-defined custom schema fields for resources of this type.
    @Default([]) List<CustomFieldModel> customFields,
  }) = _ResourceTypeModel;

  /// Deserializes a [ResourceTypeModel] from a JSON object.
  factory ResourceTypeModel.fromJson(Map<String, Object?> json) =>
      _$ResourceTypeModelFromJson(json);
}

@freezed
abstract class ResourceTypeIconDataModel with _$ResourceTypeIconDataModel {
  /// Serializable icon descriptor for a resource type.
  const factory ResourceTypeIconDataModel({
    /// Material icon code point.
    required int codePoint,

    /// Font family used to resolve [codePoint] to an icon glyph.
    required String fontFamily,
  }) = _ResourceTypeIconDataModel;

  /// Deserializes icon metadata from JSON.
  factory ResourceTypeIconDataModel.fromJson(Map<String, Object?> json) =>
      _$ResourceTypeIconDataModelFromJson(json);
}

@freezed
abstract class CustomFieldModel with _$CustomFieldModel {
  /// Serializable schema field attached to a [ResourceTypeModel].
  const factory CustomFieldModel({
    /// Internal field key used by API/resources payloads.
    required String fieldName,

    /// Human-readable label shown in UI forms.
    required String label,

    /// Data type for this custom field.
    required CustomFieldType fieldType,

    /// Indicates whether this field must be provided.
    @Default(true) bool required,

    /// Allowed values when [fieldType] is [CustomFieldType.enumType].
    @Default([]) List<String> enumValues,

    /// Optional default value with runtime type determined by [fieldType].
    Object? defaultValue,
  }) = _CustomFieldModel;

  /// Deserializes a custom field from JSON.
  factory CustomFieldModel.fromJson(Map<String, Object?> json) =>
      _$CustomFieldModelFromJson(json);
}
