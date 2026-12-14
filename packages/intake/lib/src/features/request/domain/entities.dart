class IntakeRequestData {
  const IntakeRequestData({
    required this.id,
    this.clientId,
    this.invitationId,
    this.serviceId,
    required this.formResponseId,
    this.preferredProviderId,
    this.assignedProviderId,
    required this.status,
    required this.notes,
    required this.centerId,
    required this.regionId,
    this.submittedAt,
  });

  final int id;
  final int? clientId;
  final int? invitationId;
  final int? serviceId;
  final int formResponseId;
  final int? preferredProviderId;
  final int? assignedProviderId;
  final String status;
  final String notes;
  final int centerId;
  final int regionId;
  final String? submittedAt;

  bool get isSubmitted =>
      status == "submitted" || status == "assigned" || status == "closed";

  factory IntakeRequestData.fromJson(Map<String, dynamic> json) {
    return IntakeRequestData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clientId: (json["client"] as num?)?.toInt(),
      invitationId: (json["invitation"] as num?)?.toInt(),
      serviceId: (json["service_id"] as num?)?.toInt(),
      formResponseId: (json["form_response"] as num?)?.toInt() ??
          (json["form_response_id"] as num?)?.toInt() ??
          0,
      preferredProviderId: (json["preferred_provider"] as num?)?.toInt(),
      assignedProviderId: (json["assigned_provider"] as num?)?.toInt(),
      status: (json["status"] as String?) ?? "draft",
      notes: (json["notes"] as String?) ?? "",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      submittedAt: json["submitted_at"]?.toString(),
    );
  }
}

