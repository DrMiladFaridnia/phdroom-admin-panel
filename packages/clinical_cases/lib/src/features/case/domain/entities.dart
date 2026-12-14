class ClinicalCaseData {
  const ClinicalCaseData({
    required this.id,
    required this.code,
    required this.primaryClientId,
    this.intakeId,
    required this.status,
    required this.openedAt,
    this.closedAt,
    required this.dataClass,
    required this.centerId,
    required this.regionId,
    this.clientName = '',
    this.statusLabel = '',
    this.clientPhone = '',
    this.clientAge,
    this.customerId,
    this.counselorName = '',
    this.consentStatus = 'unknown',
    this.riskLevel = 'medium',
    this.riskLabel = '',
    this.priority = 'normal',
    this.priorityLabel = '',
  });

  final int id;
  final String code;
  final int primaryClientId;
  final int? intakeId;
  final String status;
  final String clientName;
  final String statusLabel;
  final String clientPhone;
  final int? clientAge;
  final int? customerId;
  final String counselorName;
  final String consentStatus;
  final String riskLevel;
  final String riskLabel;
  final String priority;
  final String priorityLabel;
  final String openedAt;
  final String? closedAt;
  final String dataClass;
  final int centerId;
  final int regionId;

  bool get isOpen => status == "open";
  bool get isClosed => status == "closed";
  bool get isActive => status == "open" || status == "on_hold";
  bool get consentOk => consentStatus == "ok";
  bool get consentMissing => consentStatus == "missing";

  factory ClinicalCaseData.fromJson(Map<String, dynamic> json) {
    final rawClient = json["primary_client"] ??
        json["primary_client_id"] ??
        json["primaryClientId"];
    return ClinicalCaseData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      code: (json["code"] as String?) ?? "",
      primaryClientId: (rawClient as num?)?.toInt() ?? 0,
      intakeId: (json["intake_id"] as num?)?.toInt(),
      status: (json["status"] as String?) ?? "open",
      openedAt: json["opened_at"]?.toString() ?? "",
      closedAt: json["closed_at"]?.toString(),
      dataClass: (json["data_class"] as String?) ?? "clinical",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      clientName: (json["client_name"] as String?) ?? "",
      statusLabel: (json["status_label"] as String?) ?? "",
      clientPhone: (json["client_phone"] as String?) ?? "",
      clientAge: (json["client_age"] as num?)?.toInt(),
      customerId: (json["customer_id"] as num?)?.toInt(),
      counselorName: (json["counselor_name"] as String?) ?? "",
      consentStatus: (json["consent_status"] as String?) ?? "unknown",
      riskLevel: (json["risk_level"] as String?) ?? "medium",
      riskLabel: (json["risk_label"] as String?) ?? "",
      priority: (json["priority"] as String?) ?? "normal",
      priorityLabel: (json["priority_label"] as String?) ?? "",
    );
  }
}

class CaseTimelineEventData {
  const CaseTimelineEventData({
    required this.id,
    required this.eventType,
    required this.eventLabel,
    this.fromStatus = '',
    this.toStatus = '',
    this.actorName = '',
    this.note = '',
    this.createdAt = '',
    this.payload = const {},
  });

  final int id;
  final String eventType;
  final String eventLabel;
  final String fromStatus;
  final String toStatus;
  final String actorName;
  final String note;
  final String createdAt;
  final Map<String, dynamic> payload;

  String get refType => payload["ref_type"]?.toString() ?? "";
  int? get refId {
    final raw = payload["ref_id"];
    if (raw is num) return raw.toInt();
    return int.tryParse("${raw ?? ""}");
  }

  factory CaseTimelineEventData.fromJson(Map<String, dynamic> json) {
    final rawPayload = json["payload"];
    return CaseTimelineEventData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      eventType: (json["event_type"] as String?) ?? "",
      eventLabel: (json["event_label"] as String?) ?? "",
      fromStatus: (json["from_status"] as String?) ?? "",
      toStatus: (json["to_status"] as String?) ?? "",
      actorName: (json["actor_name"] as String?) ?? "",
      note: (json["note"] as String?) ?? "",
      createdAt: json["created_at"]?.toString() ?? "",
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const {},
    );
  }
}

class CaseTimelinePage {
  const CaseTimelinePage({
    required this.results,
    required this.count,
    required this.totalPages,
    required this.currentPage,
    required this.hasNext,
    required this.hasPrevious,
  });

  final List<CaseTimelineEventData> results;
  final int count;
  final int totalPages;
  final int currentPage;
  final bool hasNext;
  final bool hasPrevious;

  factory CaseTimelinePage.fromJson(Map<String, dynamic> json) {
    final raw = json["results"];
    final results = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => CaseTimelineEventData.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <CaseTimelineEventData>[];
    return CaseTimelinePage(
      results: results,
      count: (json["count"] as num?)?.toInt() ?? results.length,
      totalPages: (json["total_pages"] as num?)?.toInt() ?? 1,
      currentPage: (json["current_page"] as num?)?.toInt() ?? 1,
      hasNext: json["has_next"] == true,
      hasPrevious: json["has_previous"] == true,
    );
  }
}

class StaffLookup {
  const StaffLookup({required this.userId, required this.fullName});

  final int userId;
  final String fullName;

  factory StaffLookup.fromJson(Map<String, dynamic> json) {
    return StaffLookup(
      userId: (json["user_id"] as num?)?.toInt() ?? 0,
      fullName: (json["full_name"] as String?) ?? "",
    );
  }
}

class PersonLookup {
  const PersonLookup({
    required this.id,
    required this.fullName,
    required this.managed,
  });

  final int id;
  final String fullName;
  final bool managed;

  factory PersonLookup.client(Map<String, dynamic> json) {
    return PersonLookup(
      id: (json["client_id"] as num?)?.toInt() ?? 0,
      fullName: (json["full_name"] as String?) ?? "",
      managed: false,
    );
  }

  factory PersonLookup.managed(Map<String, dynamic> json) {
    return PersonLookup(
      id: (json["managed_person_id"] as num?)?.toInt() ?? 0,
      fullName: (json["full_name"] as String?) ?? "",
      managed: true,
    );
  }
}

class CaseMemberData {
  const CaseMemberData({
    required this.id,
    required this.clinicalCaseId,
    this.userId,
    this.clientId,
    required this.roleInCase,
    required this.validFrom,
    this.validUntil,
    this.grantId,
    this.revokedAt,
    this.userName = '',
    this.clientName = '',
    this.roleLabel = '',
  });

  final int id;
  final int clinicalCaseId;
  final int? userId;
  final int? clientId;
  final String roleInCase;
  final String userName;
  final String clientName;
  final String roleLabel;
  final String validFrom;
  final String? validUntil;
  final int? grantId;
  final String? revokedAt;

  bool get isActive => revokedAt == null || revokedAt!.isEmpty;

  factory CaseMemberData.fromJson(Map<String, dynamic> json) {
    return CaseMemberData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      userId: (json["user"] as num?)?.toInt(),
      clientId: (json["client"] as num?)?.toInt(),
      roleInCase: (json["role_in_case"] as String?) ?? "",
      validFrom: json["valid_from"]?.toString() ?? "",
      validUntil: json["valid_until"]?.toString(),
      grantId: (json["grant"] as num?)?.toInt(),
      revokedAt: json["revoked_at"]?.toString(),
      userName: (json["user_name"] as String?) ?? "",
      clientName: (json["client_name"] as String?) ?? "",
      roleLabel: (json["role_label"] as String?) ?? "",
    );
  }
}

class CasePartyData {
  const CasePartyData({
    required this.id,
    required this.clinicalCaseId,
    this.clientId,
    this.managedPersonId,
    required this.role,
    required this.confidential,
    this.revokedAt,
    this.treatable = false,
    this.treatableMissing = const [],
    this.clientName = '',
    this.managedPersonName = '',
    this.roleLabel = '',
  });

  final int id;
  final int clinicalCaseId;
  final int? clientId;
  final int? managedPersonId;
  final String role;
  final String clientName;
  final String managedPersonName;
  final String roleLabel;
  final bool confidential;
  final String? revokedAt;
  final bool treatable;
  final List<String> treatableMissing;

  bool get isActive => revokedAt == null || revokedAt!.isEmpty;

  factory CasePartyData.fromJson(Map<String, dynamic> json) {
    final missing = json["treatable_missing"];
    return CasePartyData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      clientId: (json["client"] as num?)?.toInt(),
      managedPersonId: (json["managed_person"] as num?)?.toInt(),
      role: (json["role"] as String?) ?? "",
      confidential: json["confidential"] as bool? ?? true,
      revokedAt: json["revoked_at"]?.toString(),
      treatable: json["treatable"] as bool? ?? false,
      treatableMissing: missing is List
          ? missing.map((e) => e.toString()).toList()
          : const [],
      clientName: (json["client_name"] as String?) ?? "",
      managedPersonName: (json["managed_person_name"] as String?) ?? "",
      roleLabel: (json["role_label"] as String?) ?? "",
    );
  }
}

class CasePartyNoteData {
  const CasePartyNoteData({
    required this.id,
    required this.clinicalCaseId,
    required this.subjectPartyId,
    required this.body,
    required this.confidential,
    this.visibleToPartyIds = const [],
    this.createdAt,
  });

  final int id;
  final int clinicalCaseId;
  final int subjectPartyId;
  final String body;
  final bool confidential;
  final List<int> visibleToPartyIds;
  final String? createdAt;

  factory CasePartyNoteData.fromJson(Map<String, dynamic> json) {
    final visible = json["visible_to_party_ids"];
    return CasePartyNoteData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      subjectPartyId: (json["subject_party"] as num?)?.toInt() ??
          (json["subject_party_id"] as num?)?.toInt() ??
          0,
      body: (json["body"] as String?) ?? "",
      confidential: json["confidential"] as bool? ?? true,
      visibleToPartyIds: visible is List
          ? visible
              .whereType<num>()
              .map((e) => e.toInt())
              .toList()
          : const [],
      createdAt: json["created_at"]?.toString(),
    );
  }
}

class CaseMyViewData {
  const CaseMyViewData({
    required this.caseId,
    required this.code,
    required this.status,
    required this.party,
    required this.notes,
    required this.otherParties,
  });

  final int caseId;
  final String code;
  final String status;
  final CasePartyData party;
  final List<CasePartyNoteData> notes;
  final List<CasePartyData> otherParties;

  factory CaseMyViewData.fromJson(Map<String, dynamic> json) {
    final caseMap = json["case"] is Map
        ? Map<String, dynamic>.from(json["case"] as Map)
        : <String, dynamic>{};
    final partyMap = json["party"] is Map
        ? Map<String, dynamic>.from(json["party"] as Map)
        : <String, dynamic>{};
    final notesRaw = json["notes"] is List ? json["notes"] as List : const [];
    final othersRaw =
        json["other_parties"] is List ? json["other_parties"] as List : const [];
    final caseId = (caseMap["id"] as num?)?.toInt() ?? 0;
    return CaseMyViewData(
      caseId: caseId,
      code: (caseMap["code"] as String?) ?? "",
      status: (caseMap["status"] as String?) ?? "",
      party: CasePartyData.fromJson({
        ...partyMap,
        "clinical_case": caseId,
        "client": partyMap["client_id"],
        "managed_person": partyMap["managed_person_id"],
      }),
      notes: notesRaw
          .whereType<Map>()
          .map(
            (e) => CasePartyNoteData.fromJson({
              ...Map<String, dynamic>.from(e),
              "clinical_case": caseId,
            }),
          )
          .toList(),
      otherParties: othersRaw
          .whereType<Map>()
          .map(
            (e) => CasePartyData.fromJson({
              ...Map<String, dynamic>.from(e),
              "clinical_case": caseId,
              "confidential": true,
            }),
          )
          .toList(),
    );
  }
}

class CloseImpactSession {
  const CloseImpactSession({
    required this.id,
    required this.startsAt,
    required this.status,
    required this.label,
  });

  final int id;
  final String startsAt;
  final String status;
  final String label;

  factory CloseImpactSession.fromJson(Map<String, dynamic> json) {
    return CloseImpactSession(
      id: (json["id"] as num?)?.toInt() ?? 0,
      startsAt: json["starts_at"]?.toString() ?? "",
      status: (json["status"] as String?) ?? "",
      label: (json["label"] as String?) ?? "",
    );
  }
}

class CloseImpactInvoice {
  const CloseImpactInvoice({
    required this.id,
    required this.number,
    required this.amount,
    required this.status,
  });

  final int id;
  final String number;
  final num amount;
  final String status;

  factory CloseImpactInvoice.fromJson(Map<String, dynamic> json) {
    final rawAmount = json["amount"];
    return CloseImpactInvoice(
      id: (json["id"] as num?)?.toInt() ?? 0,
      number: (json["number"] ?? json["code"] ?? "").toString(),
      amount: rawAmount is num ? rawAmount : num.tryParse("$rawAmount") ?? 0,
      status: (json["status"] as String?) ?? "",
    );
  }
}

class CloseImpactData {
  const CloseImpactData({
    required this.futureSessionsCount,
    required this.futureSessions,
    required this.unpaidInvoicesCount,
    required this.unpaidAmount,
    required this.unpaidInvoices,
  });

  final int futureSessionsCount;
  final List<CloseImpactSession> futureSessions;
  final int unpaidInvoicesCount;
  final num unpaidAmount;
  final List<CloseImpactInvoice> unpaidInvoices;

  factory CloseImpactData.fromJson(Map<String, dynamic> json) {
    final sessionsRaw = json["future_sessions"];
    final invoicesRaw = json["unpaid_invoices"];
    final rawAmount = json["unpaid_amount"];
    return CloseImpactData(
      futureSessionsCount: (json["future_sessions_count"] as num?)?.toInt() ?? 0,
      futureSessions: sessionsRaw is List
          ? sessionsRaw
              .whereType<Map>()
              .map((e) => CloseImpactSession.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      unpaidInvoicesCount: (json["unpaid_invoices_count"] as num?)?.toInt() ?? 0,
      unpaidAmount: rawAmount is num ? rawAmount : num.tryParse("$rawAmount") ?? 0,
      unpaidInvoices: invoicesRaw is List
          ? invoicesRaw
              .whereType<Map>()
              .map((e) => CloseImpactInvoice.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}
