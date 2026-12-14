// lib/app/models/center_model.dart

class CenterModel {
  final int id;
  final String name;
  final String primaryColor;
  final String description;
  final String? logoUrl;
  final String address;
  final String? logoWithText;
  final String createdAt;
  final String? expiredAt;
  final bool isActive;
  final String status;
  final int? regionId;
  final List<String> socialMedia;
  final int? centerId;
  final String? regionName;
  final int? managerId;
  final String? managerName;
  final String? domain;

  CenterModel({
    required this.id,
    required this.name,
    this.logoWithText,
    required this.description,
    this.logoUrl,
    this.primaryColor = '#1DA5D2',
    required this.address,
    required this.createdAt,
    this.expiredAt,
    required this.isActive,
    required this.status,
    this.regionId,
    this.socialMedia = const [],
    this.centerId,
    this.regionName,
    this.managerId,
    this.managerName,
    this.domain,
  });

  // =============================================
  // ✅ متدهای کمکی امن
  // =============================================
  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  static int? _toIntNullable(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is double) return value.toInt();
    return null;
  }

  static String? _toStringNullable(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    return value.toString();
  }

  static bool _toBool(dynamic value, {bool defaultValue = true}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return defaultValue;
  }

  factory CenterModel.fromJson(Map<String, dynamic> json) {
    // ✅ مدیریت social_media به صورت String یا List
    List<String> socialMediaList = [];
    final socialMediaData = json['social_media'];

    if (socialMediaData is List) {
      socialMediaList = socialMediaData
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (socialMediaData is String) {
      if (socialMediaData.isNotEmpty) {
        if (socialMediaData.contains(',')) {
          socialMediaList = socialMediaData
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        } else if (socialMediaData.contains('\n')) {
          socialMediaList = socialMediaData
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        } else {
          socialMediaList = [socialMediaData.trim()];
        }
      }
    }

    return CenterModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString() ?? json['logo']?.toString(),
      address: json['address']?.toString() ?? '',
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      expiredAt: _toStringNullable(json['expired_at']),
      isActive: _toBool(json['is_active'], defaultValue: true),
      status: json['status']?.toString() ?? 'فعال',
      regionId: _toIntNullable(json['region_id']),
      socialMedia: socialMediaList,
      centerId: _toIntNullable(json['center_id']),
      logoWithText: _toStringNullable(json['logo_with_text']),
      primaryColor: json['primary_color']?.toString() ?? '#1DA5D2',
      regionName:
          json['region_name']?.toString() ??
          json['region']?['name']?.toString(),
      // ✅ اصلاح شده - بدون cast مستقیم
      managerId: _toIntNullable(json['manager_id']),
      managerName: _toStringNullable(json['manager_name']),
      domain: _toStringNullable(json['domain']),
    );
  }

  String get bestLogoUrl => logoWithText ?? logoUrl ?? '';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'logo_url': logoUrl,
    'address': address,
    'created_at': createdAt,
    'expired_at': expiredAt,
    'is_active': isActive,
    'status': status,
    'region_id': regionId,
    'social_media': socialMedia,
    'center_id': centerId,
    'region_name': regionName,
    'primary_color': primaryColor,
    'manager_id': managerId,
    'manager_name': managerName,
    'domain': domain,
  };
}
