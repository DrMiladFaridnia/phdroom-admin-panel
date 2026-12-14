// lib/app/models/user_simple_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_simple_model.g.dart';

@JsonSerializable()
class UserSimpleModel extends Equatable {
  final int id;
  final String fullName;
  final String? username;
  final String? email;
  final String? phone;
  final String? profileImage;
  final String? role;
  final bool isActive;

  const UserSimpleModel({
    required this.id,
    required this.fullName,
    this.username,
    this.email,
    this.phone,
    this.profileImage,
    this.role,
    this.isActive = true,
  });

  factory UserSimpleModel.fromJson(Map<String, dynamic> json) {
    return UserSimpleModel(
      id: json['id'] as int? ?? 0,
      fullName:
          json['fullName'] as String? ??
          json['full_name'] as String? ??
          json['username'] as String? ??
          '',
      username: json['username'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      profileImage:
          json['profileImage'] as String? ?? json['profile_image'] as String?,
      role: json['role'] as String?,
      isActive: json['isActive'] as bool? ?? json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => _$UserSimpleModelToJson(this);

  @override
  List<Object?> get props => [id, fullName];

  String get displayName =>
      fullName.isNotEmpty ? fullName : (username ?? 'کاربر');
}
