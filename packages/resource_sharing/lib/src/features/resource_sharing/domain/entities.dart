class SharingAgreementData {
  const SharingAgreementData({
    required this.id,
    required this.hostCenterId,
    required this.hostRegionId,
    required this.guestCenterId,
    required this.guestRegionId,
    this.resourceId,
    this.poolKey = '',
    required this.capacityUnits,
    required this.remainingUnits,
    required this.validFrom,
    required this.validTo,
    required this.settlementRate,
    required this.status,
    this.title = '',
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int hostCenterId;
  final int hostRegionId;
  final int guestCenterId;
  final int guestRegionId;
  final int? resourceId;
  final String poolKey;
  final int capacityUnits;
  final int remainingUnits;
  final String validFrom;
  final String validTo;
  final String settlementRate;
  final String status;
  final String title;
  final int centerId;
  final int regionId;

  bool get isActive => status == 'active';

  factory SharingAgreementData.fromJson(Map<String, dynamic> json) {
    return SharingAgreementData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      hostCenterId: (json['host_center_id'] as num?)?.toInt() ??
          (json['center_id'] as num?)?.toInt() ??
          -1,
      hostRegionId: (json['host_region_id'] as num?)?.toInt() ??
          (json['region_id'] as num?)?.toInt() ??
          -1,
      guestCenterId: (json['guest_center_id'] as num?)?.toInt() ?? -1,
      guestRegionId: (json['guest_region_id'] as num?)?.toInt() ?? -1,
      resourceId: (json['resource_id'] as num?)?.toInt(),
      poolKey: json['pool_key']?.toString() ?? '',
      capacityUnits: (json['capacity_units'] as num?)?.toInt() ?? 0,
      remainingUnits: (json['remaining_units'] as num?)?.toInt() ?? 0,
      validFrom: json['valid_from']?.toString() ?? '',
      validTo: json['valid_to']?.toString() ?? '',
      settlementRate: json['settlement_rate']?.toString() ?? '0',
      status: json['status']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class SharingUsageData {
  const SharingUsageData({
    required this.id,
    required this.agreementId,
    this.bookingId,
    required this.units,
    required this.amount,
    required this.usedAt,
    this.journalEntryId,
    this.memo = '',
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int agreementId;
  final int? bookingId;
  final int units;
  final String amount;
  final String usedAt;
  final int? journalEntryId;
  final String memo;
  final int centerId;
  final int regionId;

  factory SharingUsageData.fromJson(Map<String, dynamic> json) {
    return SharingUsageData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      agreementId: (json['agreement_id'] as num?)?.toInt() ?? 0,
      bookingId: (json['booking_id'] as num?)?.toInt(),
      units: (json['units'] as num?)?.toInt() ?? 0,
      amount: json['amount']?.toString() ?? '0',
      usedAt: json['used_at']?.toString() ?? '',
      journalEntryId: (json['journal_entry_id'] as num?)?.toInt(),
      memo: json['memo']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}
