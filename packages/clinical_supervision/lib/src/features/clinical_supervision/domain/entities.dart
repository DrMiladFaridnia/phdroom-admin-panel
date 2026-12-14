class SupervisionAssignmentData {
  const SupervisionAssignmentData({
    required this.id,
    required this.supervisorId,
    this.caseId,
    this.providerId,
    required this.periodStart,
    this.periodEnd,
    this.frequency = 'as_needed',
    required this.reasonCode,
    required this.isActive,
    required this.centerId,
    required this.regionId,
    this.clientName = '',
    this.caseCode = '',
    this.supervisorName = '',
  });

  final int id;
  final int supervisorId;
  final int? caseId;
  final String clientName;
  final String caseCode;
  final String supervisorName;
  final int? providerId;
  final String periodStart;
  final String? periodEnd;
  final String frequency;
  final String reasonCode;
  final bool isActive;
  final int centerId;
  final int regionId;

  String get frequencyLabel {
    switch (frequency) {
      case 'weekly':
        return 'هفتگی';
      case 'biweekly':
        return 'دو هفته یک‌بار';
      case 'monthly':
        return 'ماهانه';
      case 'as_needed':
        return 'برحسب نیاز';
      default:
        return frequency;
    }
  }

  factory SupervisionAssignmentData.fromJson(Map<String, dynamic> json) {
    return SupervisionAssignmentData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      supervisorId: (json['supervisor_id'] as num?)?.toInt() ?? 0,
      caseId: (json['case_id'] as num?)?.toInt(),
      providerId: (json['provider_id'] as num?)?.toInt(),
      periodStart: json['period_start']?.toString() ?? '',
      periodEnd: json['period_end']?.toString(),
      frequency: json['frequency']?.toString() ?? 'as_needed',
      reasonCode: json['reason_code']?.toString() ?? 'supervision',
      isActive: json['is_active'] == true,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      clientName: (json['client_name'] as String?) ?? '',
      caseCode: (json['case_code'] as String?) ?? '',
      supervisorName: (json['supervisor_name'] as String?) ?? '',
    );
  }
}

class SupervisionFeedbackData {
  const SupervisionFeedbackData({
    required this.id,
    required this.assignmentId,
    required this.comment,
    required this.indicators,
    this.confidential = true,
    required this.centerId,
    required this.regionId,
    this.createdAt,
  });

  final int id;
  final int assignmentId;
  final String comment;
  final Map<String, dynamic> indicators;
  final bool confidential;
  final int centerId;
  final int regionId;
  final String? createdAt;

  factory SupervisionFeedbackData.fromJson(Map<String, dynamic> json) {
    final raw = json['indicators'];
    return SupervisionFeedbackData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      assignmentId: (json['assignment_id'] as num?)?.toInt() ?? 0,
      comment: json['comment']?.toString() ?? '',
      indicators: raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{},
      confidential: json['confidential'] != false,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class SupervisionSessionData {
  const SupervisionSessionData({
    required this.id,
    required this.assignmentId,
    required this.heldAt,
    required this.notes,
    this.confidential = true,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int assignmentId;
  final String heldAt;
  final String notes;
  final bool confidential;
  final int centerId;
  final int regionId;

  factory SupervisionSessionData.fromJson(Map<String, dynamic> json) {
    return SupervisionSessionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      assignmentId: (json['assignment_id'] as num?)?.toInt() ?? 0,
      heldAt: json['held_at']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      confidential: json['confidential'] != false,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class SupervisedCaseData {
  const SupervisedCaseData({
    required this.id,
    required this.code,
    this.clientName = '',
    this.status = '',
    this.statusLabel = '',
  });

  final int id;
  final String code;
  final String clientName;
  final String status;
  final String statusLabel;

  factory SupervisedCaseData.fromJson(Map<String, dynamic> json) {
    return SupervisedCaseData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      clientName: json['client_name']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
    );
  }
}
