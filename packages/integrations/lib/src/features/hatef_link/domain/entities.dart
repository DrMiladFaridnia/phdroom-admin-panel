class PartnerLinkData {
  const PartnerLinkData({
    required this.id,
    required this.partnerCode,
    required this.status,
    required this.scopes,
    required this.centerId,
    required this.regionId,
    this.linked = false,
    this.consentRecordIds = const [],
    this.createdAt,
    this.revokedAt,
    this.customerRef,
  });

  final int id;
  final String partnerCode;
  final String status;
  final List<String> scopes;
  final List<String> consentRecordIds;
  final int centerId;
  final int regionId;
  final bool linked;
  final String? createdAt;
  final String? revokedAt;
  final String? customerRef;

  bool get isActive => status == 'active';
  bool get isRevoked => status == 'revoked';

  factory PartnerLinkData.fromJson(Map<String, dynamic> json) {
    final scopesRaw = json['scopes'];
    final consentRaw = json['consent_record_ids'];
    return PartnerLinkData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      partnerCode: json['partner_code']?.toString() ?? 'hatef',
      status: json['status']?.toString() ?? '',
      scopes: scopesRaw is List
          ? scopesRaw.map((e) => e.toString()).toList()
          : const <String>[],
      consentRecordIds: consentRaw is List
          ? consentRaw.map((e) => e.toString()).toList()
          : const <String>[],
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      linked: json['linked'] == true || json['status']?.toString() == 'active',
      createdAt: json['created_at']?.toString(),
      revokedAt: json['revoked_at']?.toString(),
      customerRef: json['customer_ref']?.toString(),
    );
  }
}

class PartnerSyncData {
  const PartnerSyncData({
    required this.id,
    required this.linkId,
    required this.idempotencyKey,
    required this.isActive,
    required this.scopesApplied,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int linkId;
  final String idempotencyKey;
  final bool isActive;
  final List<String> scopesApplied;
  final int centerId;
  final int regionId;

  factory PartnerSyncData.fromJson(Map<String, dynamic> json) {
    final scopesRaw = json['scopes_applied'];
    return PartnerSyncData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      linkId: (json['link_id'] as num?)?.toInt() ?? 0,
      idempotencyKey: json['idempotency_key']?.toString() ?? '',
      isActive: json['is_active'] == true,
      scopesApplied: scopesRaw is List
          ? scopesRaw.map((e) => e.toString()).toList()
          : const <String>[],
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}
