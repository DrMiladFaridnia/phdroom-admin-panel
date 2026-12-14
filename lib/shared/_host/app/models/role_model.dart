// lib/app/models/role_model.dart

import 'package:flutter/material.dart';

class RoleModel {
  final int id;
  final String name;
  final String code;
  final bool isActive;
  final String? description;
  final int centerId;
  final int regionId;
  final bool setCenter;
  final List<int> accessibleCenters;
  final List<int> accessibleRegions;
  final int workflowStepCount;
  final DateTime createdAt;

  RoleModel({
    required this.id,
    required this.name,
    required this.code,
    this.isActive = true,
    this.description,
    this.centerId = -1,
    this.regionId = -1,
    this.setCenter = false,
    this.accessibleCenters = const [],
    this.accessibleRegions = const [],
    this.workflowStepCount = 0,
    required this.createdAt,
  });

  // =============================================
  // ✅ متد کمکی برای تبدیل امن به int
  // =============================================
  static int _safeParseInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  // =============================================
  // ✅ متد کمکی برای تبدیل امن لیست به List<int>
  // =============================================
  static List<int> _safeParseIntList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value
          .map((e) => _safeParseInt(e))
          .where((e) => e != null)
          .cast<int>()
          .toList();
    }
    return [];
  }

  // =============================================
  // ✅ متد کمکی برای تبدیل امن به bool
  // =============================================
  static bool _safeParseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return defaultValue;
  }

  // =============================================
  // ✅ متد کمکی برای تبدیل امن تاریخ
  // =============================================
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

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: _safeParseInt(json['id']),
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      isActive: _safeParseBool(json['is_active'], defaultValue: true),
      description: json['description']?.toString(),
      centerId: _safeParseInt(json['center_id'], defaultValue: -1),
      regionId: _safeParseInt(json['region_id'], defaultValue: -1),
      setCenter: _safeParseBool(json['set_center']),
      accessibleCenters: _safeParseIntList(json['accessible_centers']),
      accessibleRegions: _safeParseIntList(json['accessible_regions']),
      workflowStepCount: _safeParseInt(json['workflow_step_count']),
      createdAt: _safeParseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'is_active': isActive,
    'description': description,
    'center_id': centerId,
    'region_id': regionId,
    'set_center': setCenter,
    'created_at': createdAt.toIso8601String(),
  };

  // دامنه از URC/API می‌آید؛ نقش مرکز ممکن است region واقعی (>0) داشته
  // باشد — شرط قدیمی regionId==-1 باعث می‌شد isCenter=false و شل روی
  // (-1,-1) بماند → سایدبار خالی و MenuGuard همهٔ مسیرها را ببندد.
  bool get isGlobal => centerId == -1 && regionId == 0;
  bool get isRegion => centerId == -1 && regionId > 0;
  bool get isCenter => centerId > 0;
  bool get isColleague => setCenter == true;

  /// نقش مسئولِ حداقل یک مرحلهٔ گردش‌کار است؛ حذفش آن مرحله‌ها را
  /// بی‌مسئول (پیش‌فرض سامانه) می‌کند — UI باید پیش از حذف هشدار بدهد.
  bool get isWorkflowBound => workflowStepCount > 0;
  bool get hasMultipleCenters => accessibleCenters.length > 1;
  bool get hasMultipleRegions => accessibleRegions.length > 1;
  bool get needsLocationSelection => hasMultipleCenters || hasMultipleRegions;
}
