class ConsentRecordData {
  const ConsentRecordData({
    required this.id,
    required this.templateId,
    required this.templateCode,
    required this.templateTitleFa,
    required this.templateVersion,
    required this.signedBody,
    required this.subjectType,
    required this.subjectId,
    required this.signerCustomerId,
    required this.signedAt,
    required this.otpVerified,
    this.revokedAt,
    this.scope = const {},
    this.centerId = 0,
    this.regionId = 0,
  });

  final int id;
  final int templateId;
  final String templateCode;
  final String templateTitleFa;
  final int templateVersion;
  final String signedBody;
  final String subjectType;
  final int subjectId;
  final int signerCustomerId;
  final String signedAt;
  final bool otpVerified;
  final String? revokedAt;
  final Map<String, dynamic> scope;
  final int centerId;
  final int regionId;

  bool get isRevoked => revokedAt != null && revokedAt!.isNotEmpty;

  factory ConsentRecordData.fromJson(Map<String, dynamic> json) {
    return ConsentRecordData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      templateId: (json['template'] as num?)?.toInt() ?? 0,
      templateCode: (json['template_code'] as String?) ?? '',
      templateTitleFa: (json['template_title_fa'] as String?) ?? '',
      templateVersion: (json['template_version'] as num?)?.toInt() ?? 0,
      signedBody: (json['signed_body'] as String?) ?? '',
      subjectType: (json['subject_type'] as String?) ?? '',
      subjectId: (json['subject_id'] as num?)?.toInt() ?? 0,
      signerCustomerId: (json['signer_customer'] as num?)?.toInt() ?? 0,
      signedAt: json['signed_at']?.toString() ?? '',
      otpVerified: json['otp_verified'] == true,
      revokedAt: json['revoked_at']?.toString(),
      scope: json['scope'] is Map
          ? Map<String, dynamic>.from(json['scope'] as Map)
          : const {},
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
    );
  }
}

class ConsentGateResult {
  const ConsentGateResult({
    required this.allowed,
    this.reason = '',
    this.recordId,
    this.templateCode = '',
    this.templateVersion,
  });

  final bool allowed;
  final String reason;
  final int? recordId;
  final String templateCode;
  final int? templateVersion;

  factory ConsentGateResult.fromJson(Map<String, dynamic> json) {
    return ConsentGateResult(
      allowed: json['allowed'] == true,
      reason: (json['reason'] as String?) ?? '',
      recordId: (json['record_id'] as num?)?.toInt(),
      templateCode: (json['template_code'] as String?) ?? '',
      templateVersion: (json['template_version'] as num?)?.toInt(),
    );
  }
}

class SignRequestResult {
  const SignRequestResult({
    required this.signToken,
    required this.phoneTail,
    this.expiresIn = 600,
  });

  final String signToken;
  final String phoneTail;
  final int expiresIn;

  factory SignRequestResult.fromJson(Map<String, dynamic> json) {
    return SignRequestResult(
      signToken: (json['sign_token'] as String?) ?? '',
      phoneTail: (json['phone_tail'] as String?) ?? '',
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 600,
    );
  }
}

class ClientConsentData {
  const ClientConsentData({
    required this.id,
    required this.templateId,
    required this.templateCode,
    required this.templateTitleFa,
    required this.templateBody,
    required this.templateVersion,
    required this.customerId,
    required this.status,
    this.method = '',
    this.signedAt,
    this.declinedAt,
    this.signedByUserId,
    this.signedByName = '',
    this.clinicalCaseId,
    this.consentRecordId,
    this.notes = '',
    this.requiredForServices = const [],
    this.centerId = 0,
    this.regionId = 0,
  });

  final int id;
  final int templateId;
  final String templateCode;
  final String templateTitleFa;
  final String templateBody;
  final int templateVersion;
  final int customerId;
  final String status;
  final String method;
  final String? signedAt;
  final String? declinedAt;
  final int? signedByUserId;
  final String signedByName;
  final int? clinicalCaseId;
  final int? consentRecordId;
  final String notes;
  final List<String> requiredForServices;
  final int centerId;
  final int regionId;

  bool get isPending => status == 'pending';
  bool get isSigned => status == 'signed';
  bool get isDeclined => status == 'declined';

  factory ClientConsentData.fromJson(Map<String, dynamic> json) {
    final services = json['required_for_services'];
    return ClientConsentData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      templateId: (json['template'] as num?)?.toInt() ?? 0,
      templateCode: (json['template_code'] as String?) ?? '',
      templateTitleFa: (json['template_title_fa'] as String?) ?? '',
      templateBody: (json['template_body'] as String?) ?? '',
      templateVersion: (json['template_version'] as num?)?.toInt() ?? 0,
      customerId: (json['customer'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'pending',
      method: (json['method'] as String?) ?? '',
      signedAt: json['signed_at']?.toString(),
      declinedAt: json['declined_at']?.toString(),
      signedByUserId: (json['signed_by_user'] as num?)?.toInt(),
      signedByName: (json['signed_by_name'] as String?) ?? '',
      clinicalCaseId: (json['clinical_case_id'] as num?)?.toInt(),
      consentRecordId: (json['consent_record'] as num?)?.toInt(),
      notes: (json['notes'] as String?) ?? '',
      requiredForServices: services is List
          ? services.map((e) => e.toString()).toList()
          : const [],
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
    );
  }
}

class ClientConsentListResult {
  const ClientConsentListResult({
    required this.items,
    this.pendingRequiredCount = 0,
  });

  final List<ClientConsentData> items;
  final int pendingRequiredCount;

  factory ClientConsentListResult.fromJson(Map<String, dynamic> json) {
    final raw = json['items'];
    final items = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => ClientConsentData.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ClientConsentData>[];
    return ClientConsentListResult(
      items: items,
      pendingRequiredCount:
          (json['pending_required_count'] as num?)?.toInt() ?? 0,
    );
  }
}
