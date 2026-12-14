class CenterProfileData {
  const CenterProfileData({
    required this.id,
    required this.cloudCenterId,
    required this.cloudCenterName,
    required this.licenseNumber,
    required this.technicalLeadName,
    required this.publicAddress,
    required this.publicPhone,
    required this.publicEmail,
    required this.primaryColor,
    required this.secondaryColor,
    required this.logo,
    required this.customDomain,
    required this.centerCode,
    required this.isPublic,
    required this.acceptedMethods,
    required this.workingHours,
    required this.capacity,
    this.cancelPolicy = const {},
    this.noShowPolicy = const {},
    this.penaltyPolicy = const {},
    this.onlineMeetingSettings = const {},
  });

  final int id;
  final int cloudCenterId;
  final String cloudCenterName;
  final String licenseNumber;
  final String technicalLeadName;
  final String publicAddress;
  final String publicPhone;
  final String publicEmail;
  final String primaryColor;
  final String secondaryColor;
  final String logo;
  final String customDomain;
  final String centerCode;
  final bool isPublic;
  final List<String> acceptedMethods;
  final Map<String, dynamic> workingHours;
  final int? capacity;
  final Map<String, dynamic> cancelPolicy;
  final Map<String, dynamic> noShowPolicy;
  final Map<String, dynamic> penaltyPolicy;
  final Map<String, dynamic> onlineMeetingSettings;

  /// Official stamp / مهر URL (stored in online_meeting_settings.stamp_url).
  String get stamp {
    final v = onlineMeetingSettings['stamp_url'];
    return v is String ? v : '';
  }

  factory CenterProfileData.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : const {};
    return CenterProfileData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      cloudCenterId: (json['cloud_center_id'] as num?)?.toInt() ?? 0,
      cloudCenterName: (json['cloud_center_name'] as String?) ?? '',
      licenseNumber: (json['license_number'] as String?) ?? '',
      technicalLeadName: (json['technical_lead_name'] as String?) ?? '',
      publicAddress: (json['public_address'] as String?) ?? '',
      publicPhone: (json['public_phone'] as String?) ?? '',
      publicEmail: (json['public_email'] as String?) ?? '',
      primaryColor: (json['primary_color'] as String?) ?? '',
      secondaryColor: (json['secondary_color'] as String?) ?? '',
      logo: (json['logo'] as String?) ?? '',
      customDomain: (json['custom_domain'] as String?) ?? '',
      centerCode: (json['center_code'] as String?) ?? '',
      isPublic: json['is_public'] == true,
      acceptedMethods: (json['accepted_methods'] as List?)
              ?.map((e) => '$e')
              .toList() ??
          const [],
      workingHours: asMap(json['working_hours']),
      capacity: (json['capacity'] as num?)?.toInt(),
      cancelPolicy: asMap(json['cancel_policy']),
      noShowPolicy: asMap(json['no_show_policy']),
      penaltyPolicy: asMap(json['penalty_policy']),
      onlineMeetingSettings: asMap(json['online_meeting_settings']),
    );
  }
}

class CenterMyContextData {
  const CenterMyContextData({
    required this.accountMode,
    required this.isCustomer,
    required this.isCounselor,
    required this.isStaff,
    required this.roles,
    required this.centerId,
    required this.regionId,
    required this.profileComplete,
    this.defaultBranchId,
  });

  final String accountMode;
  final bool isCustomer;
  final bool isCounselor;
  final bool isStaff;
  final List<Map<String, dynamic>> roles;
  final int? defaultBranchId;
  final int centerId;
  final int regionId;
  final bool profileComplete;

  factory CenterMyContextData.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    return CenterMyContextData(
      accountMode: json['account_mode']?.toString() ?? 'staff',
      isCustomer: json['is_customer'] == true,
      isCounselor: json['is_counselor'] == true,
      isStaff: json['is_staff'] == true,
      roles: rawRoles is List
          ? rawRoles
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      defaultBranchId: (json['default_branch_id'] as num?)?.toInt(),
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      profileComplete: json['profile_complete'] == true,
    );
  }
}

class BranchData {
  const BranchData({
    required this.id,
    required this.name,
    required this.address,
    required this.isActive,
    required this.sortOrder,
  });

  final int id;
  final String name;
  final String address;
  final bool isActive;
  final int sortOrder;

  factory BranchData.fromJson(Map<String, dynamic> json) {
    return BranchData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      isActive: json['is_active'] != false,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class CenterModuleRow {
  const CenterModuleRow({
    required this.moduleName,
    required this.isActive,
    required this.isAvailable,
    required this.isCore,
  });

  final String moduleName;
  final bool isActive;
  final bool isAvailable;
  final bool isCore;

  factory CenterModuleRow.fromJson(Map<String, dynamic> json) {
    return CenterModuleRow(
      moduleName: (json['module_name'] as String?) ?? '',
      isActive: json['is_active'] != false,
      isAvailable: json['is_available'] != false,
      isCore: json['is_core'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'module_name': moduleName,
        'is_active': isActive,
        'is_available': isAvailable,
      };
}

class CenterRoleMappingRow {
  const CenterRoleMappingRow({
    required this.operationalCode,
    required this.operationalLabel,
    this.roleId,
    this.roleName = '',
    this.roleIds = const [],
    this.roleNames = const [],
    this.allowMultiple = false,
  });

  final String operationalCode;
  final String operationalLabel;
  final int? roleId;
  final String roleName;
  final List<int> roleIds;
  final List<String> roleNames;
  final bool allowMultiple;

  /// Effective mapped role ids (prefers ``roleIds``, falls back to ``roleId``).
  List<int> get effectiveRoleIds {
    if (roleIds.isNotEmpty) return roleIds;
    if (roleId != null && roleId! > 0) return [roleId!];
    return const [];
  }

  factory CenterRoleMappingRow.fromJson(Map<String, dynamic> json) {
    final ids = (json['role_ids'] as List?)
            ?.map((e) => (e as num?)?.toInt())
            .whereType<int>()
            .where((e) => e > 0)
            .toList() ??
        const <int>[];
    final names = (json['role_names'] as List?)
            ?.map((e) => '$e')
            .toList() ??
        const <String>[];
    final single = (json['role_id'] as num?)?.toInt();
    return CenterRoleMappingRow(
      operationalCode: (json['operational_code'] as String?) ?? '',
      operationalLabel: (json['operational_label'] as String?) ?? '',
      roleId: single ?? (ids.isNotEmpty ? ids.first : null),
      roleName: (json['role_name'] as String?) ??
          (names.isNotEmpty ? names.first : ''),
      roleIds: ids.isNotEmpty
          ? ids
          : (single != null && single > 0 ? [single] : const []),
      roleNames: names,
      allowMultiple: json['allow_multiple'] == true ||
          (json['operational_code'] == 'counselor'),
    );
  }

  Map<String, dynamic> toJson() => {
        'operational_code': operationalCode,
        'role_id': effectiveRoleIds.isEmpty ? null : effectiveRoleIds.first,
        'role_ids': effectiveRoleIds,
      };

  CenterRoleMappingRow copyWith({
    int? roleId,
    String? roleName,
    List<int>? roleIds,
    List<String>? roleNames,
    bool? allowMultiple,
  }) {
    final nextIds = roleIds ?? this.roleIds;
    final nextNames = roleNames ?? this.roleNames;
    final nextSingle = roleId ?? (nextIds.isNotEmpty ? nextIds.first : null);
    return CenterRoleMappingRow(
      operationalCode: operationalCode,
      operationalLabel: operationalLabel,
      roleId: nextSingle,
      roleName: roleName ??
          (nextNames.isNotEmpty ? nextNames.first : this.roleName),
      roleIds: nextIds,
      roleNames: nextNames,
      allowMultiple: allowMultiple ?? this.allowMultiple,
    );
  }
}
