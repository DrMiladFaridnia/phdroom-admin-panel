class ResourceTypeData {
  const ResourceTypeData({
    required this.id,
    required this.code,
    required this.titleFa,
    required this.isActive,
  });

  final int id;
  final String code;
  final String titleFa;
  final bool isActive;

  factory ResourceTypeData.fromJson(Map<String, dynamic> json) {
    return ResourceTypeData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] as String?) ?? '',
      titleFa: (json['title_fa'] as String?) ?? '',
      isActive: json['is_active'] != false,
    );
  }
}

class ResourcePoolRef {
  const ResourcePoolRef({required this.id, required this.name});

  final int id;
  final String name;

  factory ResourcePoolRef.fromJson(Map<String, dynamic> json) {
    return ResourcePoolRef(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
    );
  }
}

class ResourceData {
  const ResourceData({
    required this.id,
    required this.name,
    required this.typeId,
    required this.typeCode,
    required this.typeTitleFa,
    required this.capacity,
    required this.branchId,
    required this.attributes,
    required this.availableHours,
    required this.isActive,
    required this.notes,
    this.setupBufferMinutes = 0,
    this.cleanupBufferMinutes = 0,
    this.nameCorrupted = false,
    this.poolIds = const [],
    this.pools = const [],
    this.todayUsagePercent = 0,
  });

  final int id;
  final String name;
  final int typeId;
  final String typeCode;
  final String typeTitleFa;
  final int capacity;
  final int? branchId;
  final Map<String, dynamic> attributes;
  final Map<String, dynamic>? availableHours;
  final bool isActive;
  final String notes;
  final int setupBufferMinutes;
  final int cleanupBufferMinutes;
  final bool nameCorrupted;
  final List<int> poolIds;
  final List<ResourcePoolRef> pools;
  final int todayUsagePercent;

  factory ResourceData.fromJson(Map<String, dynamic> json) {
    final poolRaw = json['pools'];
    final pools = <ResourcePoolRef>[];
    if (poolRaw is List) {
      for (final e in poolRaw) {
        if (e is Map) {
          pools.add(ResourcePoolRef.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    final idRaw = json['pool_ids'];
    final poolIds = <int>[];
    if (idRaw is List) {
      for (final e in idRaw) {
        if (e is num) poolIds.add(e.toInt());
      }
    } else if (pools.isNotEmpty) {
      poolIds.addAll(pools.map((p) => p.id));
    }
    return ResourceData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      typeId: (json['type_id'] as num?)?.toInt() ?? 0,
      typeCode: (json['type_code'] as String?) ?? '',
      typeTitleFa: (json['type_title_fa'] as String?) ?? '',
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      branchId: (json['branch_id'] as num?)?.toInt(),
      attributes: json['attributes'] is Map
          ? Map<String, dynamic>.from(json['attributes'] as Map)
          : const {},
      availableHours: json['available_hours'] is Map
          ? Map<String, dynamic>.from(json['available_hours'] as Map)
          : null,
      isActive: json['is_active'] != false,
      notes: (json['notes'] as String?) ?? '',
      setupBufferMinutes:
          (json['setup_buffer_minutes'] as num?)?.toInt() ?? 0,
      cleanupBufferMinutes:
          (json['cleanup_buffer_minutes'] as num?)?.toInt() ?? 0,
      nameCorrupted: json['name_corrupted'] == true,
      poolIds: poolIds,
      pools: pools,
      todayUsagePercent:
          (json['today_usage_percent'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toCreateBody() => {
        'name': name,
        'type_id': typeId,
        'capacity': capacity,
        if (branchId != null) 'branch_id': branchId,
        'attributes': attributes,
        if (availableHours != null) 'available_hours': availableHours,
        'is_active': isActive,
        'notes': notes,
        'setup_buffer_minutes': setupBufferMinutes,
        'cleanup_buffer_minutes': cleanupBufferMinutes,
        'pool_ids': poolIds,
      };
}

class PoolServiceRef {
  const PoolServiceRef({
    required this.id,
    required this.name,
    this.kind = 'service',
  });

  final int id;
  final String name;
  final String kind;

  factory PoolServiceRef.fromJson(Map<String, dynamic> json) {
    return PoolServiceRef(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'service',
    );
  }
}

class ResourcePoolData {
  const ResourcePoolData({
    required this.id,
    required this.name,
    required this.resourceIds,
    required this.capacityOverride,
    this.branchId,
    this.concurrentCapacity,
    this.memberCount = 0,
    this.activeMemberCount = 0,
    this.services = const [],
    this.usagePercentWeek = 0,
    this.warnings = const [],
  });

  final int id;
  final String name;
  final List<int> resourceIds;
  final int? capacityOverride;
  final int? branchId;
  final int? concurrentCapacity;
  final int memberCount;
  final int activeMemberCount;
  final List<PoolServiceRef> services;
  final int usagePercentWeek;
  final List<String> warnings;

  factory ResourcePoolData.fromJson(Map<String, dynamic> json) {
    final raw = json['resource_ids'];
    final ids = <int>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is num) {
          ids.add(e.toInt());
        } else if (e is Map && e['id'] is num) {
          ids.add((e['id'] as num).toInt());
        } else if (e is String) {
          final parsed = int.tryParse(e);
          if (parsed != null) ids.add(parsed);
        }
      }
    }
    final svcRaw = json['services'];
    final services = <PoolServiceRef>[];
    if (svcRaw is List) {
      for (final e in svcRaw) {
        if (e is Map) {
          services.add(PoolServiceRef.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    final warnRaw = json['warnings'];
    final warnings = <String>[];
    if (warnRaw is List) {
      for (final e in warnRaw) {
        if (e != null && '$e'.trim().isNotEmpty) warnings.add('$e');
      }
    }
    return ResourcePoolData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      resourceIds: ids,
      capacityOverride: (json['capacity_override'] as num?)?.toInt(),
      branchId: (json['branch_id'] as num?)?.toInt(),
      concurrentCapacity: (json['concurrent_capacity'] as num?)?.toInt(),
      memberCount: (json['member_count'] as num?)?.toInt() ?? ids.length,
      activeMemberCount: (json['active_member_count'] as num?)?.toInt() ?? 0,
      services: services,
      usagePercentWeek: (json['usage_percent_week'] as num?)?.toInt() ?? 0,
      warnings: warnings,
    );
  }

  Map<String, dynamic> toCreateBody() => {
        'name': name,
        'resource_ids': resourceIds,
        'capacity_override': capacityOverride,
        'branch_id': branchId,
      };
}

class ResourceImpactData {
  const ResourceImpactData({
    required this.blocked,
    required this.message,
    required this.futureSessions,
    required this.services,
  });

  final bool blocked;
  final String message;
  final List<Map<String, dynamic>> futureSessions;
  final List<Map<String, dynamic>> services;

  factory ResourceImpactData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> asMaps(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return ResourceImpactData(
      blocked: json['blocked'] == true,
      message: (json['message'] as String?) ?? '',
      futureSessions: asMaps(
        json['future_sessions'] ?? json['future_bookings'],
      ),
      services: asMaps(json['services']),
    );
  }
}

class ResourceTimelineBlock {
  const ResourceTimelineBlock({
    required this.kind,
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    this.seats = 1,
  });

  final String kind;
  final int? id;
  final String title;
  final String startAt;
  final String endAt;
  final int seats;

  factory ResourceTimelineBlock.fromJson(Map<String, dynamic> json) {
    return ResourceTimelineBlock(
      kind: (json['kind'] as String?) ?? '',
      id: (json['id'] as num?)?.toInt(),
      title: (json['title'] as String?) ?? '',
      startAt: json['start_at']?.toString() ?? '',
      endAt: json['end_at']?.toString() ?? '',
      seats: (json['seats'] as num?)?.toInt() ?? 1,
    );
  }

  bool get isUnavailability => kind == 'resource_unavailability';
  bool get isHold => kind == 'hold';
  bool get isWorkshop => kind == 'workshop';
  bool get isSession =>
      kind == 'booking' || kind == 'service_session' || kind == 'planning_item';
}

class ResourceTimelineData {
  const ResourceTimelineData({
    required this.resourceId,
    required this.startAt,
    required this.endAt,
    required this.blocks,
    this.usagePercent = 0,
  });

  final int resourceId;
  final String startAt;
  final String endAt;
  final List<ResourceTimelineBlock> blocks;
  final int usagePercent;

  factory ResourceTimelineData.fromJson(Map<String, dynamic> json) {
    final raw = json['blocks'];
    final blocks = <ResourceTimelineBlock>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          blocks.add(
            ResourceTimelineBlock.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return ResourceTimelineData(
      resourceId: (json['resource_id'] as num?)?.toInt() ?? 0,
      startAt: json['start_at']?.toString() ?? '',
      endAt: json['end_at']?.toString() ?? '',
      blocks: blocks,
      usagePercent: (json['usage_percent'] as num?)?.toInt() ?? 0,
    );
  }
}

class ResourceUnavailabilityData {
  const ResourceUnavailabilityData({
    required this.id,
    required this.resourceId,
    required this.startAt,
    required this.endAt,
    required this.reason,
    this.note = '',
  });

  final int id;
  final int resourceId;
  final String startAt;
  final String endAt;
  final String reason;
  final String note;

  factory ResourceUnavailabilityData.fromJson(Map<String, dynamic> json) {
    return ResourceUnavailabilityData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      resourceId: (json['resource_id'] as num?)?.toInt() ?? 0,
      startAt: json['start_at']?.toString() ?? '',
      endAt: json['end_at']?.toString() ?? '',
      reason: (json['reason'] as String?) ?? 'maintenance',
      note: (json['note'] as String?) ?? '',
    );
  }
}

class UnavailabilityImpactData {
  const UnavailabilityImpactData({
    required this.blocked,
    required this.message,
    required this.affectedSessions,
  });

  final bool blocked;
  final String message;
  final List<ResourceTimelineBlock> affectedSessions;

  factory UnavailabilityImpactData.fromJson(Map<String, dynamic> json) {
    final raw = json['affected_sessions'];
    final rows = <ResourceTimelineBlock>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          rows.add(
            ResourceTimelineBlock.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return UnavailabilityImpactData(
      blocked: json['blocked'] == true,
      message: (json['message'] as String?) ?? '',
      affectedSessions: rows,
    );
  }
}

class FreeResourcesResult {
  const FreeResourcesResult({
    required this.free,
    required this.suggested,
    required this.count,
  });

  final List<ResourceData> free;
  final ResourceData? suggested;
  final int count;

  factory FreeResourcesResult.fromJson(Map<String, dynamic> json) {
    final raw = json['free'];
    final free = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => ResourceData.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ResourceData>[];
    ResourceData? suggested;
    final sug = json['suggested'];
    if (sug is Map && sug['id'] != null) {
      suggested = ResourceData.fromJson(Map<String, dynamic>.from(sug));
    }
    final count = (json['count'] as num?)?.toInt() ?? free.length;
    return FreeResourcesResult(free: free, suggested: suggested, count: count);
  }
}
