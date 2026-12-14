class ClientSummary {
  const ClientSummary({
    required this.id,
    required this.clientId,
    required this.fullName,
    required this.status,
    this.phone = '',
    this.customerId,
    this.nationalId = '',
    this.hasDossier = false,
    this.dossierStatus = '',
    this.dossierId,
  });

  final int id;
  final int clientId;
  final String fullName;
  final String status;
  final String phone;
  final int? customerId;
  final String nationalId;
  final bool hasDossier;
  final String dossierStatus;
  final int? dossierId;

  factory ClientSummary.fromJson(Map<String, dynamic> json) {
    return ClientSummary(
      id: _asInt(json['id']),
      clientId: _asInt(json['client_id'] ?? json['clientId']),
      fullName: (json['full_name'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      phone: (json['phone'] as String?) ??
          (json['phone_number'] as String?) ??
          '',
      customerId: _asNullableInt(json['customer_id'] ?? json['customerId']),
      nationalId: (json['national_id'] as String?) ?? '',
      hasDossier: json['has_dossier'] == true || json['hasDossier'] == true,
      dossierStatus: (json['dossier_status'] as String?) ??
          (json['dossierStatus'] as String?) ??
          '',
      dossierId: _asNullableInt(json['dossier_id'] ?? json['dossierId']),
    );
  }
}

class ProviderSummary {
  const ProviderSummary({
    required this.id,
    required this.fullName,
    required this.isVerified,
    required this.licenseExpiringSoon,
    this.licenseExpired = false,
    this.specialties = const [],
    this.licenseNumber = '',
    this.licenseIssuer = '',
    this.licenseExpiresAt,
    this.bio = '',
    this.deliveryModes = const [],
    this.sessionFee,
    this.commissionPercent,
    this.branchIds = const [],
    this.userProfileId,
  });

  final int id;
  final String fullName;
  final bool isVerified;
  final bool licenseExpiringSoon;
  final bool licenseExpired;
  final List<String> specialties;
  final String licenseNumber;
  final String licenseIssuer;
  final String? licenseExpiresAt;
  final String bio;
  final List<String> deliveryModes;
  final num? sessionFee;
  final num? commissionPercent;
  final List<int> branchIds;
  final int? userProfileId;

  /// پروانه هنوز ثبت نشده (بدون شماره و تاریخ).
  bool get hasLicenseRegistered =>
      licenseNumber.trim().isNotEmpty ||
      (licenseExpiresAt != null && licenseExpiresAt!.trim().isNotEmpty);

  factory ProviderSummary.fromJson(Map<String, dynamic> json) {
    return ProviderSummary(
      id: _asInt(json['id']),
      fullName: (json['full_name'] as String?) ?? '',
      isVerified: json['is_verified'] == true,
      licenseExpiringSoon: json['license_expiring_soon'] == true,
      licenseExpired: json['license_expired'] == true,
      specialties: _asStringList(json['specialties']),
      licenseNumber: (json['license_number'] as String?) ?? '',
      licenseIssuer: (json['license_issuer'] as String?) ?? '',
      licenseExpiresAt: json['license_expires_at'] as String?,
      bio: (json['bio'] as String?) ?? '',
      deliveryModes: _asStringList(json['delivery_modes']),
      sessionFee: _asNum(json['session_fee']),
      commissionPercent: _asNum(json['commission_percent']),
      branchIds: _asIntList(json['branch_ids'] ?? json['branchIds']),
      userProfileId: _asNullableInt(
        json['user_profile_id'] ?? json['userProfileId'],
      ),
    );
  }
}

class InvitationSummary {
  const InvitationSummary({
    required this.id,
    required this.targetType,
    required this.expiresAt,
    required this.usedCount,
    required this.maxUses,
    this.rawCode,
    this.revokedAt,
  });

  final int id;
  final String targetType;
  final String expiresAt;
  final int usedCount;
  final int maxUses;
  final String? rawCode;
  final String? revokedAt;

  bool get isRevoked =>
      revokedAt != null && revokedAt!.trim().isNotEmpty;

  factory InvitationSummary.fromJson(Map<String, dynamic> json) {
    return InvitationSummary(
      id: _asInt(json['id']),
      targetType: (json['target_type'] as String?) ?? '',
      expiresAt: (json['expires_at'] as String?) ?? '',
      usedCount: _asInt(json['used_count'], fallback: 0),
      maxUses: _asInt(json['max_uses'], fallback: 1),
      rawCode: json['code'] as String?,
      revokedAt: json['revoked_at'] as String?,
    );
  }
}

class ManagedPersonSummary {
  const ManagedPersonSummary({
    required this.id,
    required this.firstName,
    required this.lastName,
  });

  final int id;
  final String firstName;
  final String lastName;

  factory ManagedPersonSummary.fromJson(Map<String, dynamic> json) {
    return ManagedPersonSummary(
      id: _asInt(json['id']),
      firstName: (json['first_name'] as String?) ?? '',
      lastName: (json['last_name'] as String?) ?? '',
    );
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

num? _asNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

List<String> _asStringList(dynamic value) {
  if (value is List) {
    return value.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
  }
  if (value is String && value.trim().isNotEmpty) {
    return value
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

List<int> _asIntList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map(_asNullableInt)
      .whereType<int>()
      .toList();
}
