// lib/app/models/customer_profile_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'customer_profile_model.g.dart';

@JsonSerializable()
class CustomerProfileModel extends Equatable {
  final int id;
  final String? code;
  final String? firstName;
  final String? lastName;
  final String? nationalId;
  final String? fullName;
  final DateTime? birthDate;
  final String? gender;
  final String? phone;
  final String? phoneSecondary;
  final String? homePhone;
  final String? address;
  final bool isActive;
  final bool isVerified;
  final DateTime? lastLogin;
  final int? registrationYear;
  final String? notes;
  final Map<String, dynamic>? extraData;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int centerId;
  final int regionId;

  const CustomerProfileModel({
    required this.id,
    this.code,
    this.firstName,
    this.lastName,
    this.nationalId,
    this.fullName,
    this.birthDate,
    this.gender,
    this.phone,
    this.phoneSecondary,
    this.homePhone,
    this.address,
    this.isActive = true,
    this.isVerified = false,
    this.lastLogin,
    this.registrationYear,
    this.notes,
    this.extraData,
    required this.createdAt,
    required this.updatedAt,
    this.centerId = -1,
    this.regionId = -1,
  });

  factory CustomerProfileModel.fromJson(Map<String, dynamic> json) {
    // پشتیبانی از هر دو فرمت camelCase و snake_case
    final id = json['id'] as int? ?? 0;
    final code = json['code'] as String? ?? json['code'] as String?;
    final firstName =
        json['firstName'] as String? ?? json['first_name'] as String?;
    final lastName =
        json['lastName'] as String? ?? json['last_name'] as String?;
    final nationalId =
        json['nationalId'] as String? ?? json['national_id'] as String?;
    final fullName =
        json['fullName'] as String? ?? json['full_name'] as String?;
    final gender = json['gender'] as String?;
    final phone = json['phone'] as String?;
    final phoneSecondary =
        json['phoneSecondary'] as String? ?? json['phone_secondary'] as String?;
    final homePhone =
        json['homePhone'] as String? ?? json['home_phone'] as String?;
    final address = json['address'] as String?;
    final isActive =
        json['isActive'] as bool? ?? json['is_active'] as bool? ?? true;
    final isVerified =
        json['isVerified'] as bool? ?? json['is_verified'] as bool? ?? false;
    final notes = json['notes'] as String?;
    final extraData =
        json['extraData'] as Map<String, dynamic>? ??
        json['extra_data'] as Map<String, dynamic>?;
    final centerId =
        json['centerId'] as int? ?? json['center_id'] as int? ?? -1;
    final regionId =
        json['regionId'] as int? ?? json['region_id'] as int? ?? -1;

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      try {
        return DateTime.parse(value.toString());
      } catch (_) {
        return null;
      }
    }

    return CustomerProfileModel(
      id: id,
      code: code,
      firstName: firstName,
      lastName: lastName,
      nationalId: nationalId,
      fullName: fullName,
      birthDate: parseDate(json['birthDate'] ?? json['birth_date']),
      gender: gender,
      phone: phone,
      phoneSecondary: phoneSecondary,
      homePhone: homePhone,
      address: address,
      isActive: isActive,
      isVerified: isVerified,
      lastLogin: parseDate(json['lastLogin'] ?? json['last_login']),
      registrationYear:
          json['registrationYear'] as int? ?? json['registration_year'] as int?,
      notes: notes,
      extraData: extraData,
      createdAt:
          parseDate(json['createdAt'] ?? json['created_at']) ?? DateTime.now(),
      updatedAt:
          parseDate(json['updatedAt'] ?? json['updated_at']) ?? DateTime.now(),
      centerId: centerId,
      regionId: regionId,
    );
  }

  Map<String, dynamic> toJson() => _$CustomerProfileModelToJson(this);

  @override
  List<Object?> get props => [id, code, nationalId, phone];

  String get displayName {
    if (fullName != null && fullName!.isNotEmpty) return fullName!;
    final first = firstName ?? '';
    final last = lastName ?? '';
    final name = '$first $last'.trim();
    return name.isNotEmpty ? name : 'بدون نام';
  }

  int? get age {
    if (birthDate == null) return null;
    final today = DateTime.now();
    return today.year -
        birthDate!.year -
        ((today.month < birthDate!.month ||
                (today.month == birthDate!.month && today.day < birthDate!.day))
            ? 1
            : 0);
  }

  String get genderLabel {
    switch (gender) {
      case 'male':
        return 'مرد';
      case 'female':
        return 'زن';
      default:
        return 'نامشخص';
    }
  }

  bool get hasCompleteProfile {
    return (fullName != null && fullName!.isNotEmpty) ||
        (firstName != null && lastName != null) &&
            nationalId != null &&
            phone != null &&
            birthDate != null &&
            gender != null;
  }
}
