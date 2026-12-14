// lib/app/models/selection_option.dart

import 'package:flutter/material.dart';

// =============================================
// ✅ متدهای کمکی امن
// =============================================
int _toInt(dynamic value, {int defaultValue = 0}) {
  if (value == null) return defaultValue;
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  if (value is double) return value.toInt();
  return defaultValue;
}

String _toString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  if (value is String) return value;
  return value.toString();
}

String? _toStringNullable(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

// =============================================
// 📌 SelectionOption
// =============================================
class SelectionOption {
  final int id;
  final int regionId;
  final int centerId;
  final String title;
  final String type;
  final String? primaryColor;
  final String? role;
  final String? logoUrl;

  SelectionOption({
    required this.id,
    required this.regionId,
    required this.centerId,
    required this.title,
    required this.type,
    this.primaryColor,
    this.role,
    this.logoUrl,
  });

  // ============================================================
  //  Getters
  // ============================================================

  bool get isGlobal => type == 'global';
  bool get isRegion => type == 'region';
  bool get isCenter => type == 'center';

  IconData get icon {
    if (isGlobal) return Icons.public_rounded;
    if (isRegion) return Icons.location_city_rounded;
    return Icons.business_center_rounded;
  }

  // ============================================================
  //  JSON
  // ============================================================

  Map<String, dynamic> toJson() => {
    'id': id,
    'region_id': regionId,
    'center_id': centerId,
    'title': title,
    'type': type,
    'primary_color': primaryColor,
    'role': role,
    'logo_url': logoUrl,
  };

  factory SelectionOption.fromJson(Map<String, dynamic> json) {
    return SelectionOption(
      id: _toInt(json['id']),
      regionId: _toInt(json['region_id']),
      centerId: _toInt(json['center_id']),
      title: _toString(json['title']),
      type: _toString(json['type']),
      primaryColor: _toStringNullable(json['primary_color']),
      role: _toStringNullable(json['role']),
      logoUrl: _toStringNullable(json['logo_url'] ?? json['logo']),
    );
  }

  @override
  String toString() => 'SelectionOption(id: $id, title: $title, type: $type)';
}
