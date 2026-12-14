// lib/models/user_model.dart

class UserModel {
  final int id;
  final String username;
  final String email;
  final String? fullName;
  final bool isActive;
  final bool isSuperuser;
  final String? roleCode;
  final String? centerId;
  final DateTime dateJoined;
  final String? roleDisplay;
  final int roleCount;

  final String? phoneNumber;
  final String? nationalId;
  final String? address;
  final String? dateOfBirth;
  final String? gender; // male | female | ''
  final String? avatar; // ✅ افزودن آواتار

  final Map<int, int?>? currentRoleCenters;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.fullName,
    this.isActive = true,
    this.isSuperuser = false,
    this.roleCode,
    this.centerId,
    required this.dateJoined,
    this.roleDisplay,
    this.roleCount = 0,
    this.phoneNumber,
    this.nationalId,
    this.address,
    this.dateOfBirth,
    this.gender,
    this.avatar,
    this.currentRoleCenters,
  });

  String get genderLabel {
    switch ((gender ?? '').toLowerCase()) {
      case 'male':
        return 'آقا';
      case 'female':
        return 'خانم';
      default:
        return '—';
    }
  }

  static int? _safeParseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    if (value is bool) return value ? 1 : 0;
    return int.tryParse(value.toString());
  }

  static String? _safeParseString(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    return value.toString();
  }

  static bool _safeParseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return defaultValue;
  }

  static DateTime _safeParseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    Map<int, int?>? roleCenters;
    final rawRoleCenters = json['current_role_centers'];
    if (rawRoleCenters is Map) {
      roleCenters = {};
      rawRoleCenters.forEach((key, value) {
        final roleId = _safeParseInt(key);
        final locationId = value != null ? _safeParseInt(value) : null;
        if (roleId != null) {
          roleCenters![roleId] = locationId;
        }
      });
    }

    final Map<String, dynamic>? profile = json['profile'] is Map
        ? Map<String, dynamic>.from(json['profile'])
        : null;

    final nationalId = json['national_id'] ?? profile?['national_id'];
    final fullName =
        json['full_name'] ??
        profile?['full_name'] ??
        json['username'] ??
        'کاربر';
    final phoneNumber = json['phone_number'] ?? profile?['phone_number'];
    final address = json['address'] ?? profile?['address'];
    final dateOfBirth = json['date_of_birth'] ?? profile?['date_of_birth'];
    final gender = json['gender'] ?? profile?['gender'];
    final avatar =
        json['avatar_url'] ?? profile?['avatar'] ?? json['avatar']; // ✅ آواتار

    return UserModel(
      id: _safeParseInt(json['id']) ?? 0,
      username: _safeParseString(json['username']) ?? '',
      email: _safeParseString(json['email']) ?? '',
      fullName: _safeParseString(fullName),
      isActive: _safeParseBool(json['is_active'], defaultValue: true),
      isSuperuser: _safeParseBool(json['is_superuser'], defaultValue: false),
      roleCode: _safeParseString(profile?['role_code']),
      centerId: _safeParseString(profile?['center_id']),
      dateJoined: _safeParseDate(json['date_joined']),
      roleDisplay: _safeParseString(json['role_display']),
      roleCount: _safeParseInt(json['role_count']) ?? 0,
      phoneNumber: _safeParseString(phoneNumber),
      nationalId: _safeParseString(nationalId),
      address: _safeParseString(address),
      dateOfBirth: _safeParseString(dateOfBirth),
      gender: _safeParseString(gender),
      avatar: _safeParseString(avatar),
      currentRoleCenters: roleCenters,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'full_name': fullName,
    'is_active': isActive,
    'is_superuser': isSuperuser,
    'date_joined': dateJoined.toIso8601String(),
    'avatar': avatar,
    'phone_number': phoneNumber,
    'national_id': nationalId,
    'address': address,
    'date_of_birth': dateOfBirth,
    'gender': gender,
    'role_display': roleDisplay,
    'role_count': roleCount,
  };
}

extension UserModelSelection on UserModel {
  bool get isSelected => _selectionMap[id] ?? false;
  set isSelected(bool value) => _selectionMap[id] = value;
}

final Map<int, bool> _selectionMap = {};
