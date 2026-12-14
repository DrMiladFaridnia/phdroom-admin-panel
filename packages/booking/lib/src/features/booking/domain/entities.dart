class BookingData {
  const BookingData({
    required this.id,
    required this.code,
    required this.serviceId,
    required this.providerId,
    required this.resourceId,
    required this.clientId,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.holdExpiresAt,
    required this.policySnapshot,
    required this.parentBooking,
    required this.groupCode,
    required this.sessionIndex,
    required this.sessionCount,
  });

  final int id;
  final String code;
  final int serviceId;
  final int providerId;
  final int? resourceId;
  final int clientId;
  final String startAt;
  final String endAt;
  final String status;
  final String? holdExpiresAt;
  final Map<String, dynamic> policySnapshot;
  final int? parentBooking;
  final String groupCode;
  final int sessionIndex;
  final int sessionCount;

  factory BookingData.fromJson(Map<String, dynamic> json) {
    return BookingData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] as String?) ?? '',
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      providerId: (json['provider_id'] as num?)?.toInt() ?? 0,
      resourceId: (json['resource_id'] as num?)?.toInt(),
      clientId: (json['client_id'] as num?)?.toInt() ?? 0,
      startAt: (json['start_at'] as String?) ?? '',
      endAt: (json['end_at'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      holdExpiresAt: json['hold_expires_at'] as String?,
      policySnapshot: json['policy_snapshot'] is Map
          ? Map<String, dynamic>.from(json['policy_snapshot'] as Map)
          : const <String, dynamic>{},
      parentBooking: (json['parent_booking'] as num?)?.toInt(),
      groupCode: (json['group_code'] as String?) ?? '',
      sessionIndex: (json['session_index'] as num?)?.toInt() ?? 1,
      sessionCount: (json['session_count'] as num?)?.toInt() ?? 1,
    );
  }
}

class SlotSearchResult {
  const SlotSearchResult({
    required this.serviceId,
    required this.providerId,
    required this.resourceId,
    required this.start,
    required this.end,
    required this.durationMinutes,
  });

  final int serviceId;
  final int providerId;
  final int? resourceId;
  final String start;
  final String end;
  final int durationMinutes;

  factory SlotSearchResult.fromJson(Map<String, dynamic> json) {
    return SlotSearchResult(
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      providerId: (json['provider_id'] as num?)?.toInt() ?? 0,
      resourceId: (json['resource_id'] as num?)?.toInt(),
      start: (json['start'] as String?) ?? '',
      end: (json['end'] as String?) ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
    );
  }
}

class PenaltyInfo {
  const PenaltyInfo({
    required this.penaltyAmount,
    required this.currency,
    this.withinFreeWindow = true,
    this.hoursUntilStart,
  });

  final int penaltyAmount;
  final String currency;
  final bool withinFreeWindow;
  final double? hoursUntilStart;

  factory PenaltyInfo.fromJson(Map<String, dynamic> json) {
    final hours = json['hours_until_start'];
    return PenaltyInfo(
      penaltyAmount: (json['penalty_amount'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] as String?) ?? 'IRT',
      withinFreeWindow: json['within_free_window'] is bool
          ? json['within_free_window'] as bool
          : true,
      hoursUntilStart: hours is num ? hours.toDouble() : null,
    );
  }
}
