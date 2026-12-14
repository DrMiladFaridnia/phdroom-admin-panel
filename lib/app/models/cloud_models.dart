// lib/app/models/cloud_models.dart

// =============================================
// ✅ متدهای کمکی مشترک
// =============================================
int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? 0;
  if (value is double) return value.toInt();
  return 0;
}

int? _toIntNullable(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  if (value is double) return value.toInt();
  return null;
}

String? _toStringNullable(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

bool _toBool(dynamic value, {bool defaultValue = true}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) {
    return value == '1' || value.toLowerCase() == 'true';
  }
  return defaultValue;
}

List<String> _parseStringList(dynamic data) {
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

// =============================================
// 📌 مدل منطقه
// =============================================
class RegionModel {
  final int id;
  final String name;
  final String description;
  final String? logoUrl;
  final String? logoWithText;
  final String address;
  final String? location;
  final String createdAt;
  final String? expiredAt;
  final bool isActive;
  final String status;
  final String? domain;
  final String primaryColor;
  final int? managerId;
  final String? managerName;
  int centerCount;
  List<String> modules;

  RegionModel({
    required this.id,
    required this.name,
    this.logoWithText,
    required this.description,
    this.logoUrl,
    required this.address,
    this.location,
    required this.createdAt,
    this.expiredAt,
    this.domain,
    required this.isActive,
    required this.status,
    this.centerCount = 0,
    this.primaryColor = '#1DA5D2',
    this.modules = const [],
    this.managerId,
    this.managerName,
  });

  factory RegionModel.fromJson(Map<String, dynamic> json) {
    return RegionModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      logoUrl: _toStringNullable(json['logo_url']),
      address: json['address']?.toString() ?? '',
      location: _toStringNullable(json['location']),
      domain: _toStringNullable(json['domain']),
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      expiredAt: _toStringNullable(json['expired_at']),
      isActive: _toBool(json['is_active']),
      status: json['status']?.toString() ?? 'فعال',
      logoWithText: _toStringNullable(json['logo_with_text']),
      centerCount: _toInt(json['center_count']),
      primaryColor: json['primary_color']?.toString() ?? '#1DA5D2',
      modules: _parseStringList(json['modules']),
      // ✅ اصلاح شده
      managerId: _toIntNullable(json['manager_id']),
      managerName: _toStringNullable(json['manager_name']),
    );
  }

  String get bestLogoUrl => logoWithText ?? logoUrl ?? '';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'logo_url': logoUrl,
    'address': address,
    'location': location,
    'created_at': createdAt,
    'expired_at': expiredAt,
    'is_active': isActive,
    'status': status,
    'center_count': centerCount,
    'modules': modules,
    'primary_color': primaryColor,
    'manager_id': managerId,
    'manager_name': managerName,
  };
}

// =============================================
// 📌 مدل مرکز (در cloud_models.dart)
// =============================================
class CenterModel {
  final int id;
  final String primaryColor;
  final String name;
  final String description;
  final String? logoUrl;
  final String address;
  final String createdAt;
  final String? expiredAt;
  final bool isActive;
  final String status;
  final int? regionId;
  final int? managerId;
  final String? managerName;

  CenterModel({
    required this.id,
    required this.name,
    required this.description,
    this.logoUrl,
    required this.address,
    this.primaryColor = '#1DA5D2',
    required this.createdAt,
    this.expiredAt,
    required this.isActive,
    required this.status,
    this.regionId,
    this.managerId,
    this.managerName,
  });

  factory CenterModel.fromJson(Map<String, dynamic> json) {
    return CenterModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      logoUrl: _toStringNullable(json['logo_url']),
      address: json['address']?.toString() ?? '',
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      expiredAt: _toStringNullable(json['expired_at']),
      isActive: _toBool(json['is_active']),
      primaryColor: json['primary_color']?.toString() ?? '#1DA5D2',
      status: json['status']?.toString() ?? 'فعال',
      regionId: _toIntNullable(json['region_id']),
      // ✅ اصلاح شده
      managerId: _toIntNullable(json['manager_id']),
      managerName: _toStringNullable(json['manager_name']),
    );
  }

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
    'primary_color': primaryColor,
    'manager_id': managerId,
    'manager_name': managerName,
  };
}
