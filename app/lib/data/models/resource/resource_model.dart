import 'package:freezed_annotation/freezed_annotation.dart';

import '../resource_type/resource_type_model.dart';

part 'resource_model.freezed.dart';
part 'resource_model.g.dart';

@freezed
abstract class ResourceModel with _$ResourceModel {
  const factory ResourceModel({
    @JsonKey(name: '_id') required String id,
    required String name,
    required ResourceTypeModel resourceType,
    required String status,
    @Default({}) Map<String, dynamic> customFieldValues,
    String? location,
    String? image,
    @Default({}) Map<String, dynamic> weeklySchedule, // ← champ ajouté
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ResourceModel;

  factory ResourceModel.fromJson(Map<String, dynamic> json) =>
      _$ResourceModelFromJson(json);
}