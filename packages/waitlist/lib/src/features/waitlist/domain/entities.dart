class WaitlistEntryData {
  const WaitlistEntryData({
    required this.id,
    required this.clientId,
    required this.serviceId,
    this.providerId,
    required this.preferredStart,
    required this.preferredEnd,
    required this.priority,
    required this.status,
    this.offeredUntil,
    this.offeredStartAt,
    this.offeredEndAt,
    this.offeredProviderId,
    this.offeredResourceId,
    this.bookingId,
    this.sourceBookingId,
    this.followUpNote = '',
    required this.centerId,
    required this.regionId,
    this.createdAt,
  });

  final int id;
  final int clientId;
  final int serviceId;
  final int? providerId;
  final String preferredStart;
  final String preferredEnd;
  final int priority;
  final String status;
  final String? offeredUntil;
  final String? offeredStartAt;
  final String? offeredEndAt;
  final int? offeredProviderId;
  final int? offeredResourceId;
  final int? bookingId;
  final int? sourceBookingId;
  final String followUpNote;
  final int centerId;
  final int regionId;
  final String? createdAt;

  bool get isWaiting => status == 'waiting';
  bool get isOffered => status == 'offered';
  bool get isBooked => status == 'booked';

  factory WaitlistEntryData.fromJson(Map<String, dynamic> json) {
    return WaitlistEntryData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clientId: (json['client_id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      providerId: (json['provider_id'] as num?)?.toInt(),
      preferredStart: json['preferred_start']?.toString() ?? '',
      preferredEnd: json['preferred_end']?.toString() ?? '',
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'waiting',
      offeredUntil: json['offered_until']?.toString(),
      offeredStartAt: json['offered_start_at']?.toString(),
      offeredEndAt: json['offered_end_at']?.toString(),
      offeredProviderId: (json['offered_provider_id'] as num?)?.toInt(),
      offeredResourceId: (json['offered_resource_id'] as num?)?.toInt(),
      bookingId: (json['booking_id'] as num?)?.toInt(),
      sourceBookingId: (json['source_booking_id'] as num?)?.toInt(),
      followUpNote: (json['follow_up_note'] as String?) ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      createdAt: json['created_at']?.toString(),
    );
  }

  WaitlistEntryData copyWith({String? followUpNote}) {
    return WaitlistEntryData(
      id: id,
      clientId: clientId,
      serviceId: serviceId,
      providerId: providerId,
      preferredStart: preferredStart,
      preferredEnd: preferredEnd,
      priority: priority,
      status: status,
      offeredUntil: offeredUntil,
      offeredStartAt: offeredStartAt,
      offeredEndAt: offeredEndAt,
      offeredProviderId: offeredProviderId,
      offeredResourceId: offeredResourceId,
      bookingId: bookingId,
      sourceBookingId: sourceBookingId,
      followUpNote: followUpNote ?? this.followUpNote,
      centerId: centerId,
      regionId: regionId,
      createdAt: createdAt,
    );
  }
}

class WaitlistAcceptResult {
  const WaitlistAcceptResult({
    required this.entry,
    required this.bookingId,
    required this.bookingCode,
    required this.bookingStatus,
  });

  final WaitlistEntryData entry;
  final int bookingId;
  final String bookingCode;
  final String bookingStatus;

  factory WaitlistAcceptResult.fromJson(Map<String, dynamic> json) {
    final entryRaw = json['entry'];
    return WaitlistAcceptResult(
      entry: WaitlistEntryData.fromJson(
        entryRaw is Map
            ? Map<String, dynamic>.from(entryRaw)
            : <String, dynamic>{},
      ),
      bookingId: (json['booking_id'] as num?)?.toInt() ?? 0,
      bookingCode: (json['booking_code'] as String?) ?? '',
      bookingStatus: (json['booking_status'] as String?) ?? '',
    );
  }
}
