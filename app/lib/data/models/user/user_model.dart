import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    required String name,
    required String email,
    required String role,
    @JsonKey(
      defaultValue:
          'https://res.cloudinary.com/dvc2qvxjv/image/upload/v1774360371/Default_pfp_wftbqp.jpg',
    )
    @Default(
      'https://res.cloudinary.com/dvc2qvxjv/image/upload/v1774360371/Default_pfp_wftbqp.jpg',
    )
    String imageURL,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, Object?> json) =>
      _$UserModelFromJson(json);
}
