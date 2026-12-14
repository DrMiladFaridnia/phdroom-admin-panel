class SessionNoteData {
  const SessionNoteData({
    required this.id,
    required this.sessionId,
    required this.body,
    this.authorId,
    this.updatedAt,
  });

  final int id;
  final int sessionId;
  final String body;
  final int? authorId;
  final String? updatedAt;

  factory SessionNoteData.fromJson(Map<String, dynamic> json) {
    return SessionNoteData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      sessionId: (json["session"] as num?)?.toInt() ?? 0,
      body: (json["body"] as String?) ?? "",
      authorId: (json["author"] as num?)?.toInt(),
      updatedAt: json["updated_at"]?.toString(),
    );
  }
}

class ServiceSessionData {
  const ServiceSessionData({
    required this.id,
    required this.bookingId,
    required this.caseId,
    required this.providerId,
    required this.startAt,
    required this.endAt,
    required this.mode,
    required this.attendance,
    required this.status,
    this.lockedAt,
    required this.dataClass,
    required this.centerId,
    required this.regionId,
    this.note,
    this.clientId,
    this.serviceId,
    this.resourceId,
    this.bookingStatus,
    this.sessionIndex = 1,
    this.sessionCount = 1,
    this.clientName = "",
    this.consentOk,
    this.apiPackageLabel = "",
    this.resourceName = "",
    this.providerName = "",
    this.coverageLabel = "",
  });

  final int id;
  final int bookingId;
  final int caseId;
  final int providerId;
  final String startAt;
  final String endAt;
  final String mode;
  final String attendance;
  final String status;
  final String? lockedAt;
  final String dataClass;
  final int centerId;
  final int regionId;
  final SessionNoteData? note;
  final int? clientId;
  final int? serviceId;
  final int? resourceId;
  final String? bookingStatus;
  final int sessionIndex;
  final int sessionCount;
  final String clientName;
  final bool? consentOk;
  final String apiPackageLabel;
  final String resourceName;
  final String providerName;
  final String coverageLabel;

  bool get isLocked => status == "locked";
  bool get isCancelled => status == "cancelled";
  bool get isDocumented => status == "documented";
  bool get isScheduled => status == "scheduled";
  bool get isInProgress => status == "in_progress";
  bool get isEditable => !isLocked && !isCancelled;
  bool get hasNote => note != null && note!.body.trim().isNotEmpty;
  bool get isOnline => mode == "online" || mode == "hybrid";
  bool get isPendingPayment => bookingStatus == "pending_payment";
  bool get isConfirmedBooking => bookingStatus == "confirmed";
  bool get isUnpaid =>
      bookingStatus == "pending_payment" || bookingStatus == "held";

  String get packageLabel {
    if (apiPackageLabel.trim().isNotEmpty) return apiPackageLabel.trim();
    if (sessionCount <= 1) return "";
    return "جلسه $sessionIndex از $sessionCount";
  }

  factory ServiceSessionData.fromJson(Map<String, dynamic> json) {
    final rawNote = json["note"];
    return ServiceSessionData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      bookingId: (json["booking_id"] as num?)?.toInt() ?? 0,
      caseId: (json["case_id"] as num?)?.toInt() ?? 0,
      providerId: (json["provider_id"] as num?)?.toInt() ?? 0,
      startAt: json["start_at"]?.toString() ?? "",
      endAt: json["end_at"]?.toString() ?? "",
      mode: (json["mode"] as String?) ?? "in_person",
      attendance: (json["attendance"] as String?) ?? "unknown",
      status: (json["status"] as String?) ?? "scheduled",
      lockedAt: json["locked_at"]?.toString(),
      dataClass: (json["data_class"] as String?) ?? "clinical",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      note: rawNote is Map
          ? SessionNoteData.fromJson(Map<String, dynamic>.from(rawNote))
          : null,
      clientId: (json["client_id"] as num?)?.toInt(),
      serviceId: (json["service_id"] as num?)?.toInt(),
      resourceId: (json["resource_id"] as num?)?.toInt(),
      bookingStatus: json["booking_status"]?.toString(),
      sessionIndex: (json["session_index"] as num?)?.toInt() ?? 1,
      sessionCount: (json["session_count"] as num?)?.toInt() ?? 1,
      clientName: (json["client_name"] as String?) ?? "",
      consentOk: json["consent_ok"] is bool ? json["consent_ok"] as bool : null,
      apiPackageLabel: (json["package_label"] as String?) ?? "",
      resourceName: (json["resource_name"] as String?) ?? "",
      providerName: (json["provider_name"] as String?) ?? "",
      coverageLabel: (json["coverage_label"] as String?) ?? "",
    );
  }
}
