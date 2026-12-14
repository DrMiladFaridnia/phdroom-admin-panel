// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_simple_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserSimpleModel _$UserSimpleModelFromJson(Map<String, dynamic> json) =>
    UserSimpleModel(
      id: (json['id'] as num).toInt(),
      fullName: json['fullName'] as String,
      username: json['username'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      profileImage: json['profileImage'] as String?,
      role: json['role'] as String?,
      isActive: json['isActive'] as bool? ?? true,
    );

Map<String, dynamic> _$UserSimpleModelToJson(UserSimpleModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'fullName': instance.fullName,
      'username': instance.username,
      'email': instance.email,
      'phone': instance.phone,
      'profileImage': instance.profileImage,
      'role': instance.role,
      'isActive': instance.isActive,
    };
