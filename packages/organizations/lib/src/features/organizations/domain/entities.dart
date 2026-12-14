class OrganizationData {
  const OrganizationData({
    required this.id,
    required this.name,
    required this.isActive,
    required this.centerId,
    required this.regionId,
    this.nationalId = '',
    this.orgCostPercent = 70,
    this.employeeCostPercent = 30,
    this.employeeSessionCap = 0,
  });

  final int id;
  final String name;
  final String nationalId;
  final bool isActive;
  final num orgCostPercent;
  final num employeeCostPercent;
  final int employeeSessionCap;
  final int centerId;
  final int regionId;

  factory OrganizationData.fromJson(Map<String, dynamic> json) {
    return OrganizationData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      nationalId: json['national_id']?.toString() ?? '',
      isActive: json['is_active'] == true,
      orgCostPercent: (json['org_cost_percent'] as num?) ?? 70,
      employeeCostPercent: (json['employee_cost_percent'] as num?) ?? 30,
      employeeSessionCap: (json['employee_session_cap'] as num?)?.toInt() ?? 0,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class OrgContractData {
  const OrgContractData({
    required this.id,
    required this.organizationId,
    required this.quotaUnits,
    required this.consumedUnits,
    required this.remainingUnits,
    required this.startsAt,
    required this.endsAt,
    required this.centerId,
    required this.regionId,
    this.title = '',
    this.isActive = true,
    this.coveredServiceTypes = const [],
  });

  final int id;
  final int organizationId;
  final String title;
  final int quotaUnits;
  final int consumedUnits;
  final int remainingUnits;
  final String startsAt;
  final String endsAt;
  final bool isActive;
  final List<String> coveredServiceTypes;
  final int centerId;
  final int regionId;

  factory OrgContractData.fromJson(Map<String, dynamic> json) {
    final covered = json['covered_service_types'];
    return OrgContractData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      quotaUnits: (json['quota_units'] as num?)?.toInt() ?? 0,
      consumedUnits: (json['consumed_units'] as num?)?.toInt() ?? 0,
      remainingUnits: (json['remaining_units'] as num?)?.toInt() ?? 0,
      startsAt: json['starts_at']?.toString() ?? '',
      endsAt: json['ends_at']?.toString() ?? '',
      isActive: json['is_active'] != false,
      coveredServiceTypes: covered is List
          ? covered.map((e) => e.toString()).toList()
          : const [],
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class OrgMemberData {
  const OrgMemberData({
    required this.id,
    required this.organizationId,
    required this.customerId,
    required this.consentAt,
    required this.centerId,
    required this.regionId,
    this.customerDisplay = '',
    this.isActive = true,
    this.isRepresentative = false,
  });

  final int id;
  final int organizationId;
  final int customerId;
  final String customerDisplay;
  final String consentAt;
  final bool isActive;
  final bool isRepresentative;
  final int centerId;
  final int regionId;

  factory OrgMemberData.fromJson(Map<String, dynamic> json) {
    return OrgMemberData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      customerId: (json['customer_id'] as num?)?.toInt() ?? 0,
      customerDisplay: json['customer_display']?.toString() ?? '',
      consentAt: json['consent_at']?.toString() ?? '',
      isActive: json['is_active'] != false,
      isRepresentative: json['is_representative'] == true,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class JobDefinitionData {
  const JobDefinitionData({
    required this.id,
    required this.title,
    required this.definingOrgId,
    required this.definingOrgName,
    required this.status,
    required this.isPublic,
    required this.centerId,
    required this.regionId,
    this.description = '',
    this.suggestedPath = '',
    this.requiredSkills = const [],
    this.requiredCourseIds = const [],
    this.relatedProgramIds = const [],
  });

  final int id;
  final String title;
  final String description;
  final int definingOrgId;
  final String definingOrgName;
  final String suggestedPath;
  final List<String> requiredSkills;
  final List<int> requiredCourseIds;
  final List<int> relatedProgramIds;
  final String status;
  final bool isPublic;
  final int centerId;
  final int regionId;

  factory JobDefinitionData.fromJson(Map<String, dynamic> json) {
    List<int> ids(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => (e is num) ? e.toInt() : int.tryParse('$e') ?? 0)
          .where((e) => e > 0)
          .toList();
    }

    final skills = json['required_skills'];
    return JobDefinitionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      definingOrgId: (json['defining_org_id'] as num?)?.toInt() ?? 0,
      definingOrgName: json['defining_org_name']?.toString() ?? '',
      suggestedPath: json['suggested_path']?.toString() ?? '',
      requiredSkills: skills is List
          ? skills.map((e) => e.toString()).toList()
          : const [],
      requiredCourseIds: ids(json['required_course_ids']),
      relatedProgramIds: ids(json['related_program_ids']),
      status: json['status']?.toString() ?? 'draft',
      isPublic: json['is_public'] != false,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

/// GW4-03 · فرصت شغلی دستگاهی + گردش وضعیت.
class JobOpportunityData {
  const JobOpportunityData({
    required this.id,
    required this.title,
    required this.organizationId,
    required this.organizationName,
    required this.category,
    required this.status,
    required this.isPublic,
    required this.centerId,
    required this.regionId,
    this.description = '',
    this.skills = const [],
    this.placeLabel = '',
    this.timeLabel = '',
    this.daysLeft = 0,
  });

  final int id;
  final String title;
  final String description;
  final int organizationId;
  final String organizationName;
  final String category;
  final String status;
  final bool isPublic;
  final List<String> skills;
  final String placeLabel;
  final String timeLabel;
  final int daysLeft;
  final int centerId;
  final int regionId;

  factory JobOpportunityData.fromJson(Map<String, dynamic> json) {
    final skills = json['skills'];
    return JobOpportunityData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      organizationName: json['organization_name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'employment',
      status: json['status']?.toString() ?? 'draft',
      isPublic: json['is_public'] != false,
      skills: skills is List ? skills.map((e) => e.toString()).toList() : const [],
      placeLabel: json['place_label']?.toString() ?? '',
      timeLabel: json['time_label']?.toString() ?? '',
      daysLeft: (json['days_left'] as num?)?.toInt() ?? 0,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

/// GW4-02 · مسیر متقاضی کاریابی (C-02) برای ادمین کارشناس.
class KariyabApplicantData {
  const KariyabApplicantData({
    required this.id,
    required this.status,
    required this.membershipStatus,
    required this.centerId,
    required this.regionId,
    this.applicantDegree = '',
    this.o06Active = false,
    this.jobs = const [],
  });

  final int id;
  final String status;
  final String membershipStatus;
  final String applicantDegree;
  final bool o06Active;
  final List<Map<String, dynamic>> jobs;
  final int centerId;
  final int regionId;

  factory KariyabApplicantData.fromJson(Map<String, dynamic> json) {
    final jobsRaw = json['jobs'];
    return KariyabApplicantData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'draft',
      membershipStatus: json['membership_status']?.toString() ?? 'unpaid',
      applicantDegree: json['applicant_degree']?.toString() ?? '',
      o06Active: json['o06_active'] == true,
      jobs: jobsRaw is List
          ? jobsRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

/// GW4-04 · متقاضی در scope سازمان کارفرما.
class EmployerApplicationData {
  const EmployerApplicationData({
    required this.id,
    required this.status,
    required this.opportunityId,
    required this.organizationId,
    required this.centerId,
    required this.regionId,
    this.title = '',
    this.customerId = 0,
    this.message = '',
  });

  final String id;
  final String status;
  final String opportunityId;
  final int organizationId;
  final int customerId;
  final String title;
  final String message;
  final int centerId;
  final int regionId;

  factory EmployerApplicationData.fromJson(Map<String, dynamic> json) {
    return EmployerApplicationData(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      opportunityId: json['opportunity_id']?.toString() ?? '',
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      customerId: (json['customer_id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

/// GW4-04 · H-04 پیش‌نویس خلاصه پرونده.
class EmployerCaseSummaryData {
  const EmployerCaseSummaryData({
    required this.id,
    required this.organizationId,
    required this.customerId,
    required this.humanApproved,
    required this.isEffective,
    required this.centerId,
    required this.regionId,
    this.applicationId,
    this.draftBody = '',
    this.approvedById,
    this.appliedAt = '',
  });

  final int id;
  final int organizationId;
  final int customerId;
  final int? applicationId;
  final String draftBody;
  final bool humanApproved;
  final int? approvedById;
  final String appliedAt;
  final bool isEffective;
  final int centerId;
  final int regionId;

  factory EmployerCaseSummaryData.fromJson(Map<String, dynamic> json) {
    return EmployerCaseSummaryData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      customerId: (json['customer_id'] as num?)?.toInt() ?? 0,
      applicationId: (json['application_id'] as num?)?.toInt(),
      draftBody: json['draft_body']?.toString() ?? '',
      humanApproved: json['human_approved'] == true,
      approvedById: (json['approved_by_id'] as num?)?.toInt(),
      appliedAt: json['applied_at']?.toString() ?? '',
      isEffective: json['is_effective'] == true,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class OrgAggregateReportData {
  const OrgAggregateReportData({
    required this.id,
    required this.organizationId,
    required this.periodStart,
    required this.periodEnd,
    required this.membersCount,
    required this.activeMembersCount,
    required this.contractsCount,
    required this.quotaUnits,
    required this.consumedUnits,
    required this.remainingUnits,
    required this.centerId,
    required this.regionId,
    this.generatedAt = '',
  });

  final int id;
  final int organizationId;
  final String periodStart;
  final String periodEnd;
  final int membersCount;
  final int activeMembersCount;
  final int contractsCount;
  final int quotaUnits;
  final int consumedUnits;
  final int remainingUnits;
  final String generatedAt;
  final int centerId;
  final int regionId;

  factory OrgAggregateReportData.fromJson(Map<String, dynamic> json) {
    return OrgAggregateReportData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      periodStart: json['period_start']?.toString() ?? '',
      periodEnd: json['period_end']?.toString() ?? '',
      membersCount: (json['members_count'] as num?)?.toInt() ?? 0,
      activeMembersCount: (json['active_members_count'] as num?)?.toInt() ?? 0,
      contractsCount: (json['contracts_count'] as num?)?.toInt() ?? 0,
      quotaUnits: (json['quota_units'] as num?)?.toInt() ?? 0,
      consumedUnits: (json['consumed_units'] as num?)?.toInt() ?? 0,
      remainingUnits: (json['remaining_units'] as num?)?.toInt() ?? 0,
      generatedAt: json['generated_at']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}
