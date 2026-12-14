class ReferralData {
  const ReferralData({
    required this.id,
    required this.caseId,
    this.fromProviderId,
    this.toProviderId,
    this.toCenterId,
    this.consentRecordId,
    required this.status,
    required this.payload,
    this.attachmentIds = const [],
    this.outcomeSummary = '',
    this.outcomeAt,
    this.grantId,
    this.sentAt,
    this.decidedAt,
    required this.centerId,
    required this.regionId,
    this.createdAt,
    this.clientLabel = '',
    this.caseLabel = '',
    this.fromProviderLabel = '',
    this.toProviderLabel = '',
    this.fromCenterLabel = '',
    this.toCenterLabel = '',
    this.reasonSummary = '',
    this.specialtyNeeded = '',
    this.urgency = '',
    this.destinationType = '',
  });

  final int id;
  final int caseId;
  final int? fromProviderId;
  final int? toProviderId;
  final int? toCenterId;
  final int? consentRecordId;
  final String status;
  final Map<String, dynamic> payload;
  final List<int> attachmentIds;
  final String outcomeSummary;
  final String? outcomeAt;
  final int? grantId;
  final String? sentAt;
  final String? decidedAt;
  final int centerId;
  final int regionId;
  final String? createdAt;
  final String clientLabel;
  final String caseLabel;
  final String fromProviderLabel;
  final String toProviderLabel;
  final String fromCenterLabel;
  final String toCenterLabel;
  final String reasonSummary;
  final String specialtyNeeded;
  final String urgency;
  final String destinationType;

  bool get isDraft => status == 'draft';
  bool get isSent => status == 'sent';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isCompleted => status == 'completed';
  bool get isIncomingSent => isSent;

  String get displayClient =>
      clientLabel.isNotEmpty ? clientLabel : (caseLabel.isNotEmpty ? caseLabel : 'مراجع');

  String get displayReason {
    if (reasonSummary.isNotEmpty) return reasonSummary;
    final fromPayload = payload['reason_summary']?.toString() ?? '';
    if (fromPayload.isNotEmpty) return fromPayload;
    final specialty = specialtyNeeded.isNotEmpty
        ? specialtyNeeded
        : (payload['specialty_needed']?.toString() ?? '');
    return specialty.isNotEmpty ? specialty : '—';
  }

  String get displayUrgency {
    final raw = urgency.isNotEmpty
        ? urgency
        : (payload['urgency']?.toString() ?? '');
    switch (raw) {
      case 'high':
        return 'فوری';
      case 'medium':
        return 'متوسط';
      case 'low':
        return 'عادی';
      default:
        return raw.isEmpty ? '—' : raw;
    }
  }

  String get displayOrigin {
    final center = fromCenterLabel.isNotEmpty ? fromCenterLabel : 'مرکز';
    final provider = fromProviderLabel.isNotEmpty ? fromProviderLabel : '—';
    return '$center / $provider';
  }

  String get displayDestination {
    final center = toCenterLabel.isNotEmpty ? toCenterLabel : 'مرکز';
    final provider = toProviderLabel.isNotEmpty ? toProviderLabel : '—';
    if (resolvedDestinationType == 'center' && toProviderLabel.isEmpty) {
      return center;
    }
    return '$center / $provider';
  }

  String get resolvedDestinationType {
    if (destinationType.isNotEmpty) return destinationType;
    final fromPayload = payload['destination_type']?.toString() ?? '';
    if (fromPayload.isNotEmpty) return fromPayload;
    if (toProviderId != null) return 'counselor';
    if (toCenterId != null) return 'center';
    return '';
  }

  factory ReferralData.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    final payload = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : <String, dynamic>{};
    final rawAttachments = json['attachment_ids'];
    final attachments = <int>[];
    if (rawAttachments is List) {
      for (final item in rawAttachments) {
        if (item is num) attachments.add(item.toInt());
      }
    }
    return ReferralData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      caseId: (json['case_id'] as num?)?.toInt() ?? 0,
      fromProviderId: (json['from_provider_id'] as num?)?.toInt(),
      toProviderId: (json['to_provider_id'] as num?)?.toInt(),
      toCenterId: (json['to_center_id'] as num?)?.toInt(),
      consentRecordId: (json['consent_record_id'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'draft',
      payload: payload,
      attachmentIds: attachments,
      outcomeSummary: json['outcome_summary']?.toString() ?? '',
      outcomeAt: json['outcome_at']?.toString(),
      grantId: (json['grant_id'] as num?)?.toInt(),
      sentAt: json['sent_at']?.toString(),
      decidedAt: json['decided_at']?.toString(),
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      createdAt: json['created_at']?.toString(),
      clientLabel: json['client_label']?.toString() ?? '',
      caseLabel: json['case_label']?.toString() ?? '',
      fromProviderLabel: json['from_provider_label']?.toString() ?? '',
      toProviderLabel: json['to_provider_label']?.toString() ?? '',
      fromCenterLabel: json['from_center_label']?.toString() ?? '',
      toCenterLabel: json['to_center_label']?.toString() ?? '',
      reasonSummary: json['reason_summary']?.toString() ??
          payload['reason_summary']?.toString() ??
          '',
      specialtyNeeded: json['specialty_needed']?.toString() ??
          payload['specialty_needed']?.toString() ??
          '',
      urgency: json['urgency']?.toString() ??
          payload['urgency']?.toString() ??
          '',
      destinationType: json['destination_type']?.toString() ??
          payload['destination_type']?.toString() ??
          '',
    );
  }
}
