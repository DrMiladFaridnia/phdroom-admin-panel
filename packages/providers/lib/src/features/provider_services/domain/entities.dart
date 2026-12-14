class ProviderServiceLink {
  const ProviderServiceLink({
    required this.id,
    required this.serviceId,
    required this.centerId,
    required this.regionId,
    required this.customDurationMinutes,
    required this.customPrice,
    required this.isActive,
  });

  final int id;
  final int serviceId;
  final int centerId;
  final int regionId;
  final int? customDurationMinutes;
  final int? customPrice;
  final bool isActive;

  factory ProviderServiceLink.fromJson(Map<String, dynamic> json) {
    return ProviderServiceLink(
      id: (json['id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      customDurationMinutes:
          (json['custom_duration_minutes'] as num?)?.toInt(),
      customPrice: (json['custom_price'] as num?)?.toInt(),
      isActive: json['is_active'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'service_id': serviceId,
        if (customDurationMinutes != null)
          'custom_duration_minutes': customDurationMinutes,
        if (customPrice != null) 'custom_price': customPrice,
        'is_active': isActive,
      };
}

class ExpiringLicenseRow {
  const ExpiringLicenseRow({
    required this.id,
    required this.fullName,
    required this.licenseNumber,
    required this.licenseExpiresAt,
    required this.licenseExpired,
    required this.licenseExpiringSoon,
  });

  final int id;
  final String fullName;
  final String licenseNumber;
  final String? licenseExpiresAt;
  final bool licenseExpired;
  final bool licenseExpiringSoon;

  factory ExpiringLicenseRow.fromJson(Map<String, dynamic> json) {
    return ExpiringLicenseRow(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (json['full_name'] as String?) ?? '',
      licenseNumber: (json['license_number'] as String?) ?? '',
      licenseExpiresAt: json['license_expires_at'] as String?,
      licenseExpired: json['license_expired'] == true,
      licenseExpiringSoon: json['license_expiring_soon'] == true,
    );
  }
}
