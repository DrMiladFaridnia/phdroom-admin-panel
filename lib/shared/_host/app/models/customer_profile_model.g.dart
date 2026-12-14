// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_profile_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerProfileModel _$CustomerProfileModelFromJson(
  Map<String, dynamic> json,
) => CustomerProfileModel(
  id: (json['id'] as num).toInt(),
  code: json['code'] as String?,
  firstName: json['firstName'] as String?,
  lastName: json['lastName'] as String?,
  nationalId: json['nationalId'] as String?,
  fullName: json['fullName'] as String?,
  birthDate: json['birthDate'] == null
      ? null
      : DateTime.parse(json['birthDate'] as String),
  gender: json['gender'] as String?,
  phone: json['phone'] as String?,
  phoneSecondary: json['phoneSecondary'] as String?,
  homePhone: json['homePhone'] as String?,
  address: json['address'] as String?,
  isActive: json['isActive'] as bool? ?? true,
  isVerified: json['isVerified'] as bool? ?? false,
  lastLogin: json['lastLogin'] == null
      ? null
      : DateTime.parse(json['lastLogin'] as String),
  registrationYear: (json['registrationYear'] as num?)?.toInt(),
  notes: json['notes'] as String?,
  extraData: json['extraData'] as Map<String, dynamic>?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  centerId: (json['centerId'] as num?)?.toInt() ?? -1,
  regionId: (json['regionId'] as num?)?.toInt() ?? -1,
);

Map<String, dynamic> _$CustomerProfileModelToJson(
  CustomerProfileModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'nationalId': instance.nationalId,
  'fullName': instance.fullName,
  'birthDate': instance.birthDate?.toIso8601String(),
  'gender': instance.gender,
  'phone': instance.phone,
  'phoneSecondary': instance.phoneSecondary,
  'homePhone': instance.homePhone,
  'address': instance.address,
  'isActive': instance.isActive,
  'isVerified': instance.isVerified,
  'lastLogin': instance.lastLogin?.toIso8601String(),
  'registrationYear': instance.registrationYear,
  'notes': instance.notes,
  'extraData': instance.extraData,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'centerId': instance.centerId,
  'regionId': instance.regionId,
};
