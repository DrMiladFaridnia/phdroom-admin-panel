class ServiceResourceRequirementData {
  const ServiceResourceRequirementData({
    required this.resourceGroupId,
    required this.quantity,
    this.id,
  });

  final int? id;
  final int resourceGroupId;
  final int quantity;

  factory ServiceResourceRequirementData.fromJson(Map<String, dynamic> json) {
    final gid = (json['resource_group_id'] as num?)?.toInt() ??
        (json['resource_pool_id'] as num?)?.toInt() ??
        0;
    return ServiceResourceRequirementData(
      id: (json['id'] as num?)?.toInt(),
      resourceGroupId: gid,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'resource_group_id': resourceGroupId,
        'resource_pool_id': resourceGroupId,
        'quantity': quantity,
      };
}

class ServiceData {
  const ServiceData({
    required this.id,
    required this.name,
    required this.description,
    required this.durationMinutes,
    required this.basePrice,
    required this.currency,
    required this.deliveryModes,
    required this.minAge,
    required this.maxAge,
    required this.prerequisites,
    required this.isActive,
    required this.sortOrder,
    required this.centerId,
    required this.regionId,
    this.bufferMinutes = 0,
    this.requiredResourceType = '',
    this.resourcePoolId,
    this.resourceRequirements = const [],
    this.eligibleProviderIds = const [],
    this.eligibleRoleCodes = const [],
    this.eligibleSpecialties = const [],
    this.warnings = const [],
    this.needsResourceCompletion = false,
    this.resourceCompletionStatus,
  });

  final int id;
  final String name;
  final String description;
  final int durationMinutes;
  final int bufferMinutes;
  final int basePrice;
  final String currency;
  final List<String> deliveryModes;
  final int? minAge;
  final int? maxAge;
  final List<dynamic> prerequisites;
  final bool isActive;
  final int sortOrder;
  final int centerId;
  final int regionId;
  final String requiredResourceType;
  final int? resourcePoolId;
  final List<ServiceResourceRequirementData> resourceRequirements;
  final List<int> eligibleProviderIds;
  final List<String> eligibleRoleCodes;
  final List<String> eligibleSpecialties;
  final List<String> warnings;
  final bool needsResourceCompletion;
  final String? resourceCompletionStatus;

  factory ServiceData.fromJson(Map<String, dynamic> json) {
    final reqRaw = json['resource_requirements'];
    final requirements = <ServiceResourceRequirementData>[];
    if (reqRaw is List) {
      for (final e in reqRaw) {
        if (e is Map) {
          requirements.add(
            ServiceResourceRequirementData.fromJson(
              Map<String, dynamic>.from(e),
            ),
          );
        }
      }
    }
    return ServiceData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      bufferMinutes: (json['buffer_minutes'] as num?)?.toInt() ?? 0,
      basePrice: (json['base_price'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] as String?) ?? 'IRT',
      deliveryModes: (json['delivery_modes'] as List?)
              ?.map((e) => '$e')
              .toList() ??
          const [],
      minAge: (json['min_age'] as num?)?.toInt(),
      maxAge: (json['max_age'] as num?)?.toInt(),
      prerequisites: (json['prerequisites'] as List?) ?? const [],
      isActive: json['is_active'] != false,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      requiredResourceType:
          (json['required_resource_type'] as String?)?.trim() ?? '',
      resourcePoolId: (json['resource_pool_id'] as num?)?.toInt(),
      resourceRequirements: requirements,
      eligibleProviderIds: _asIntList(json['eligible_provider_ids']),
      eligibleRoleCodes: _asStringList(json['eligible_role_codes']),
      eligibleSpecialties: _asStringList(json['eligible_specialties']),
      warnings: _asStringList(json['warnings']),
      needsResourceCompletion: json['needs_resource_completion'] == true,
      resourceCompletionStatus:
          json['resource_completion_status'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'duration_minutes': durationMinutes,
        'buffer_minutes': bufferMinutes,
        'base_price': basePrice,
        'currency': currency,
        'delivery_modes': deliveryModes,
        'required_resource_type': requiredResourceType,
        'resource_pool_id': resourcePoolId,
        'resource_requirements': [
          for (final r in resourceRequirements) r.toJson(),
        ],
        'eligible_provider_ids': eligibleProviderIds,
        'eligible_role_codes': eligibleRoleCodes,
        'eligible_specialties': eligibleSpecialties,
        'min_age': minAge,
        'max_age': maxAge,
        'prerequisites': prerequisites,
        'is_active': isActive,
        'sort_order': sortOrder,
      };

  /// Pool code from prerequisites (e.g. general_room / play_therapy).
  String get requiredResourcePool {
    for (final item in prerequisites) {
      if (item is Map && '${item['kind']}' == 'resource_pool') {
        return '${item['code'] ?? ''}';
      }
    }
    return '';
  }

  /// Deposit rule map: {mode: none|percent|fixed, value: num}.
  Map<String, dynamic> get depositRule {
    for (final item in prerequisites) {
      if (item is Map && '${item['kind']}' == 'deposit') {
        return Map<String, dynamic>.from(item);
      }
    }
    return const {'kind': 'deposit', 'mode': 'none', 'value': 0};
  }

  static List<dynamic> buildPrerequisites({
    required String resourcePool,
    required String depositMode,
    required num depositValue,
    List<dynamic> extras = const [],
  }) {
    final out = <dynamic>[
      for (final e in extras)
        if (e is! Map ||
            ('${e['kind']}' != 'resource_pool' && '${e['kind']}' != 'deposit'))
          e,
    ];
    if (resourcePool.trim().isNotEmpty) {
      out.add({'kind': 'resource_pool', 'code': resourcePool.trim()});
    }
    out.add({
      'kind': 'deposit',
      'mode': depositMode,
      'value': depositValue,
    });
    return out;
  }
}

List<int> _asIntList(dynamic raw) {
  if (raw is! List) return const [];
  final out = <int>[];
  for (final e in raw) {
    if (e is num) {
      out.add(e.toInt());
    } else {
      final parsed = int.tryParse('$e');
      if (parsed != null) out.add(parsed);
    }
  }
  return out;
}

List<String> _asStringList(dynamic raw) {
  if (raw is! List) return const [];
  return [
    for (final e in raw)
      if ('$e'.trim().isNotEmpty) '$e'.trim(),
  ];
}
