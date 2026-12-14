// lib/app/models/region_model.dart

class RegionModel {
  final int id;
  final String name;
  final String description;
  final String? logoUrl;
  final String address;
  final String createdAt;
  final String? expiredAt;
  final bool isActive;
  final String status;
  final List<String> socialMedia;
  final String primaryColor;
  final int? managerId;
  final String? managerName;
  final String? domain;
  int centerCount;
  List<String> modules;

  RegionModel({
    required this.id,
    required this.name,
    required this.description,
    this.logoUrl,
    required this.address,
    required this.createdAt,
    this.expiredAt,
    required this.isActive,
    required this.status,
    this.socialMedia = const [],
    this.primaryColor = '#1DA5D2',
    this.centerCount = 0,
    this.modules = const [],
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

  static List<String> _parseStringList(dynamic data) {
    if (data is List) {
      return data
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (data is String && data.isNotEmpty) {
      if (data.contains(',')) {
        return data
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      return [data.trim()];
    }
    return [];
  }

  factory RegionModel.fromJson(Map<String, dynamic> json) {
    return RegionModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      logoUrl: _toStringNullable(json['logo_url']),
      address: json['address']?.toString() ?? '',
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      expiredAt: _toStringNullable(json['expired_at']),
      isActive: _toBool(json['is_active']),
      status: json['status']?.toString() ?? 'فعال',
      socialMedia: _parseStringList(json['social_media']),
      primaryColor: json['primary_color']?.toString() ?? '#1DA5D2',
      centerCount: _toInt(json['center_count']),
      modules: _parseStringList(json['modules']),
      // ✅ اصلاح شده - بدون cast مستقیم
      managerId: _toIntNullable(json['manager_id']),
      managerName: _toStringNullable(json['manager_name']),
      domain: _toStringNullable(json['domain']),
    );
  }

  String get bestLogoUrl => logoUrl ?? '';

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
    'social_media': socialMedia,
    'primary_color': primaryColor,
    'center_count': centerCount,
    'modules': modules,
    'manager_id': managerId,
    'manager_name': managerName,
    'domain': domain,
  };
}
