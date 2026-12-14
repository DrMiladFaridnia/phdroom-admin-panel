/// Current tenant scope for API calls (center + region).
class TenantContext {
  const TenantContext({
    required this.centerId,
    required this.regionId,
    this.centerCode = '',
  });

  final int centerId;
  final int regionId;
  final String centerCode;

  TenantContext copyWith({
    int? centerId,
    int? regionId,
    String? centerCode,
  }) {
    return TenantContext(
      centerId: centerId ?? this.centerId,
      regionId: regionId ?? this.regionId,
      centerCode: centerCode ?? this.centerCode,
    );
  }
}
