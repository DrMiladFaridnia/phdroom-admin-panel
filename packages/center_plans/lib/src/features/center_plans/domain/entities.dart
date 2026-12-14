class CenterPlanData {
  const CenterPlanData({
    required this.id,
    required this.name,
    required this.moduleNames,
    required this.durationDays,
    required this.status,
    required this.centerId,
    required this.regionId,
    this.maxCounselors,
    this.maxBranches,
    this.monthlySessionQuota,
    this.documentStorageQuotaMb,
  });

  final int id;
  final String name;
  final List<String> moduleNames;
  final int durationDays;
  final String status;
  final int centerId;
  final int regionId;
  final int? maxCounselors;
  final int? maxBranches;
  final int? monthlySessionQuota;
  final int? documentStorageQuotaMb;

  bool get isActive => status == 'active';

  factory CenterPlanData.fromJson(Map<String, dynamic> json) {
    final rawModules = json['module_names'];
    final modules = <String>[];
    if (rawModules is List) {
      for (final item in rawModules) {
        final name = item?.toString() ?? '';
        if (name.isNotEmpty) modules.add(name);
      }
    }
    int? asInt(dynamic v) => v == null ? null : (v as num?)?.toInt();
    return CenterPlanData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      moduleNames: modules,
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'active',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      maxCounselors: asInt(json['max_counselors']),
      maxBranches: asInt(json['max_branches']),
      monthlySessionQuota: asInt(json['monthly_session_quota']),
      documentStorageQuotaMb: asInt(json['document_storage_quota_mb']),
    );
  }
}

class CenterSubscriptionData {
  const CenterSubscriptionData({
    required this.id,
    required this.planId,
    this.planName,
    this.planModuleNames = const [],
    required this.status,
    required this.startsAt,
    this.endsAt,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int planId;
  final String? planName;
  final List<String> planModuleNames;
  final String status;
  final String startsAt;
  final String? endsAt;
  final int centerId;
  final int regionId;

  bool get isLive => status == 'active' || status == 'trial';

  factory CenterSubscriptionData.fromJson(Map<String, dynamic> json) {
    final rawModules = json['plan_module_names'];
    final modules = <String>[];
    if (rawModules is List) {
      for (final item in rawModules) {
        final name = item?.toString() ?? '';
        if (name.isNotEmpty) modules.add(name);
      }
    }
    return CenterSubscriptionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      planId: (json['plan'] as num?)?.toInt() ?? 0,
      planName: json['plan_name']?.toString(),
      planModuleNames: modules,
      status: json['status']?.toString() ?? 'active',
      startsAt: json['starts_at']?.toString() ?? '',
      endsAt: json['ends_at']?.toString(),
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}
