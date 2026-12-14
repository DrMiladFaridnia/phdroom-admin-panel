class ShiftData {
  const ShiftData({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.weekday,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.isActive,
    this.deliveryMode = 'in_person',
    this.resourceId,
  });

  final int id;
  final String ownerType;
  final int ownerId;
  final int? weekday;
  final String? startDate;
  final String? endDate;
  final String startTime;
  final String endTime;
  final bool isActive;
  /// in_person | online | both
  final String deliveryMode;
  final int? resourceId;

  factory ShiftData.fromJson(Map<String, dynamic> json) {
    return ShiftData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ownerType: (json['owner_type'] as String?) ?? 'provider',
      ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
      weekday: (json['weekday'] as num?)?.toInt(),
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
      startTime: (json['start_time'] as String?) ?? '00:00:00',
      endTime: (json['end_time'] as String?) ?? '00:00:00',
      isActive: json['is_active'] != false,
      deliveryMode: (json['delivery_mode'] as String?)?.trim().isNotEmpty == true
          ? (json['delivery_mode'] as String).trim()
          : 'in_person',
      resourceId: (json['resource_id'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'owner_type': ownerType,
        'owner_id': ownerId,
        'weekday': weekday,
        'start_date': startDate,
        'end_date': endDate,
        'start_time': startTime,
        'end_time': endTime,
        'is_active': isActive,
        'delivery_mode': deliveryMode,
        'resource_id': resourceId,
      };
}

class AvailabilityExceptionData {
  const AvailabilityExceptionData({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.kind,
    required this.date,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.reason,
    required this.isActive,
  });

  final int id;
  final String ownerType;
  final int ownerId;
  final String kind;
  final String? date;
  final String? startDate;
  final String? endDate;
  final String? startTime;
  final String? endTime;
  final String reason;
  final bool isActive;

  factory AvailabilityExceptionData.fromJson(Map<String, dynamic> json) {
    return AvailabilityExceptionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ownerType: (json['owner_type'] as String?) ?? 'provider',
      ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
      kind: (json['kind'] as String?) ?? 'block',
      date: json['date'] as String?,
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      reason: (json['reason'] as String?) ?? '',
      isActive: json['is_active'] != false,
    );
  }
}

class FreeSlotData {
  const FreeSlotData({
    required this.start,
    required this.end,
  });

  final String start;
  final String end;

  factory FreeSlotData.fromJson(Map<String, dynamic> json) {
    return FreeSlotData(
      start: (json['start'] as String?) ?? '',
      end: (json['end'] as String?) ?? '',
    );
  }
}

int _feedInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _feedDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int? _feedIntN(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

bool? _feedBoolN(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final t = value.toLowerCase();
    if (t == 'true' || t == '1') return true;
    if (t == 'false' || t == '0') return false;
  }
  return null;
}

String _feedStr(dynamic value, {String fallback = ''}) {
  final text = value?.toString();
  if (text == null || text.isEmpty) return fallback;
  return text;
}

Map<String, dynamic> _feedMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

class CalendarAppointmentItem {
  const CalendarAppointmentItem({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.providerId,
    required this.resourceId,
    required this.mode,
    required this.status,
    required this.attendance,
    required this.caseId,
    required this.bookingId,
    required this.clientId,
    required this.clientName,
    required this.serviceId,
    required this.paymentStatus,
    required this.consentOk,
    required this.packageLabel,
  });

  final int id;
  final String title;
  final String startAt;
  final String endAt;
  final int? providerId;
  final int? resourceId;
  final String mode;
  final String status;
  final String attendance;
  final int? caseId;
  final int? bookingId;
  final int? clientId;
  final String clientName;
  final int? serviceId;
  final String paymentStatus;
  final bool? consentOk;
  final String packageLabel;

  factory CalendarAppointmentItem.fromJson(Map<String, dynamic> json) {
    final session = _feedMap(json['session']);
    final package = json['package'];
    var packageLabel = _feedStr(session['package_label']);
    if (package is String && package.trim().isNotEmpty) {
      packageLabel = package.trim();
    } else if (package is Map) {
      final label = _feedStr(
        package['package_label'] ?? package['label'] ?? package['title'],
      );
      if (label.trim().isNotEmpty) packageLabel = label.trim();
    }
    final consent = _feedBoolN(json['consent_ok']) ?? _feedBoolN(session['consent_ok']);
    return CalendarAppointmentItem(
      id: _feedInt(json['id']),
      title: _feedStr(json['title']).trim().isEmpty ? 'نوبت' : _feedStr(json['title']),
      startAt: _feedStr(json['start_at']),
      endAt: _feedStr(json['end_at']),
      providerId: _feedIntN(json['provider_id'] ?? session['provider_id']),
      resourceId: _feedIntN(json['resource_id'] ?? session['resource_id']),
      mode: _feedStr(json['mode'] ?? session['mode']).isEmpty
          ? 'in_person'
          : _feedStr(json['mode'] ?? session['mode']),
      status: _feedStr(json['status'] ?? session['status']),
      attendance: _feedStr(json['attendance'] ?? session['attendance']),
      caseId: _feedIntN(json['case_id'] ?? session['case_id']),
      bookingId: _feedIntN(json['booking_id'] ?? session['booking_id']),
      clientId: _feedIntN(json['client_id'] ?? session['client_id']),
      clientName: _feedStr(json['client_name'] ?? session['client_name']),
      serviceId: _feedIntN(json['service_id'] ?? session['service_id']),
      paymentStatus: _feedStr(
        json['payment_status'] ?? session['payment_status'] ?? session['booking_status'],
      ),
      consentOk: consent,
      packageLabel: packageLabel,
    );
  }

  CalendarAppointmentItem copyWith({
    String? startAt,
    String? endAt,
    int? providerId,
    int? resourceId,
    String? status,
    String? attendance,
    bool clearResourceId = false,
  }) {
    return CalendarAppointmentItem(
      id: id,
      title: title,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      providerId: providerId ?? this.providerId,
      resourceId: clearResourceId ? null : (resourceId ?? this.resourceId),
      mode: mode,
      status: status ?? this.status,
      attendance: attendance ?? this.attendance,
      caseId: caseId,
      bookingId: bookingId,
      clientId: clientId,
      clientName: clientName,
      serviceId: serviceId,
      paymentStatus: paymentStatus,
      consentOk: consentOk,
      packageLabel: packageLabel,
    );
  }
}

class CalendarWorkshopItem {
  const CalendarWorkshopItem({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.providerId,
    required this.resourceId,
    required this.mode,
    required this.capacity,
    required this.enrolled,
    required this.serviceId,
    required this.isPublished,
  });

  final int id;
  final String title;
  final String startAt;
  final String endAt;
  final int? providerId;
  final int? resourceId;
  final String mode;
  final int capacity;
  final int enrolled;
  final int? serviceId;
  final bool isPublished;

  factory CalendarWorkshopItem.fromJson(Map<String, dynamic> json) {
    return CalendarWorkshopItem(
      id: _feedInt(json['id']),
      title: _feedStr(json['title']).trim().isEmpty ? 'کلاس' : _feedStr(json['title']),
      startAt: _feedStr(json['start_at']),
      endAt: _feedStr(json['end_at']),
      providerId: _feedIntN(json['provider_id']),
      resourceId: _feedIntN(json['resource_id']),
      mode: _feedStr(json['mode']).isEmpty ? 'in_person' : _feedStr(json['mode']),
      capacity: _feedInt(json['capacity']),
      enrolled: _feedInt(json['enrolled']),
      serviceId: _feedIntN(json['service_id']),
      isPublished: json['is_published'] != false,
    );
  }
}

class CalendarBlockItem {
  const CalendarBlockItem({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.ownerType,
    required this.ownerId,
    required this.reason,
  });

  final int id;
  final String title;
  final String startAt;
  final String endAt;
  final String ownerType;
  final int ownerId;
  final String reason;

  factory CalendarBlockItem.fromJson(Map<String, dynamic> json) {
    final reason = _feedStr(json['reason']);
    final title = _feedStr(json['title']);
    return CalendarBlockItem(
      id: _feedInt(json['id']),
      title: title.trim().isEmpty ? (reason.trim().isEmpty ? 'مسدود / مرخصی' : reason) : title,
      startAt: _feedStr(json['start_at']),
      endAt: _feedStr(json['end_at']),
      ownerType: _feedStr(json['owner_type']).isEmpty ? 'provider' : _feedStr(json['owner_type']),
      ownerId: _feedInt(json['owner_id']),
      reason: reason,
    );
  }
}

class CalendarShiftItem {
  const CalendarShiftItem({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.weekday,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
  });

  final int id;
  final String ownerType;
  final int ownerId;
  final int? weekday;
  final String? startDate;
  final String? endDate;
  final String startTime;
  final String endTime;

  factory CalendarShiftItem.fromJson(Map<String, dynamic> json) {
    return CalendarShiftItem(
      id: _feedInt(json['id']),
      ownerType: _feedStr(json['owner_type']).isEmpty ? 'provider' : _feedStr(json['owner_type']),
      ownerId: _feedInt(json['owner_id']),
      weekday: _feedIntN(json['weekday']),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      startTime: _feedStr(json['start_time']),
      endTime: _feedStr(json['end_time']),
    );
  }
}

class CalendarFeedData {
  const CalendarFeedData({
    required this.dateFrom,
    required this.dateTo,
    required this.branchId,
    required this.bufferMinutes,
    required this.appointments,
    required this.workshops,
    required this.blocks,
    required this.shifts,
    required this.busyDays,
    required this.busyDayCounts,
  });

  final String dateFrom;
  final String dateTo;
  final int? branchId;
  final int bufferMinutes;
  final List<CalendarAppointmentItem> appointments;
  final List<CalendarWorkshopItem> workshops;
  final List<CalendarBlockItem> blocks;
  final List<CalendarShiftItem> shifts;
  final List<String> busyDays;
  final Map<String, int> busyDayCounts;

  factory CalendarFeedData.fromJson(Map<String, dynamic> json) {
    List<T> readList<T>(String key, T Function(Map<String, dynamic>) map) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => map(Map<String, dynamic>.from(e)))
          .toList();
    }

    final counts = <String, int>{};
    final rawCounts = json['busy_day_counts'];
    if (rawCounts is Map) {
      rawCounts.forEach((key, value) {
        counts[key.toString()] = _feedInt(value);
      });
    }
    final busy = <String>[];
    final rawBusy = json['busy_days'];
    if (rawBusy is List) {
      for (final day in rawBusy) {
        final text = day?.toString() ?? '';
        if (text.isNotEmpty) busy.add(text);
      }
    }
    return CalendarFeedData(
      dateFrom: _feedStr(json['date_from']),
      dateTo: _feedStr(json['date_to']),
      branchId: _feedIntN(json['branch_id']),
      bufferMinutes: _feedInt(json['buffer_minutes']),
      appointments: readList('appointments', CalendarAppointmentItem.fromJson),
      workshops: readList('workshops', CalendarWorkshopItem.fromJson),
      blocks: readList('blocks', CalendarBlockItem.fromJson),
      shifts: readList('shifts', CalendarShiftItem.fromJson),
      busyDays: busy,
      busyDayCounts: counts,
    );
  }

  static const empty = CalendarFeedData(
    dateFrom: '',
    dateTo: '',
    branchId: null,
    bufferMinutes: 0,
    appointments: <CalendarAppointmentItem>[],
    workshops: <CalendarWorkshopItem>[],
    blocks: <CalendarBlockItem>[],
    shifts: <CalendarShiftItem>[],
    busyDays: <String>[],
    busyDayCounts: <String, int>{},
  );

  CalendarFeedData copyWith({
    List<CalendarAppointmentItem>? appointments,
    List<CalendarWorkshopItem>? workshops,
    List<CalendarBlockItem>? blocks,
    List<CalendarShiftItem>? shifts,
    List<String>? busyDays,
    Map<String, int>? busyDayCounts,
    int? bufferMinutes,
  }) {
    return CalendarFeedData(
      dateFrom: dateFrom,
      dateTo: dateTo,
      branchId: branchId,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      appointments: appointments ?? this.appointments,
      workshops: workshops ?? this.workshops,
      blocks: blocks ?? this.blocks,
      shifts: shifts ?? this.shifts,
      busyDays: busyDays ?? this.busyDays,
      busyDayCounts: busyDayCounts ?? this.busyDayCounts,
    );
  }
}

class SchedulingSettingsData {
  const SchedulingSettingsData({
    required this.interSessionBufferMinutes,
    required this.defaultRoomAutoAllocate,
    required this.workingHours,
    this.maxDailySessions = 0,
  });

  final int interSessionBufferMinutes;
  final bool defaultRoomAutoAllocate;
  final Map<String, dynamic> workingHours;
  /// ۰ = بدون سقف
  final int maxDailySessions;

  factory SchedulingSettingsData.fromJson(Map<String, dynamic> json) {
    return SchedulingSettingsData(
      interSessionBufferMinutes: _feedInt(json['inter_session_buffer_minutes']),
      defaultRoomAutoAllocate: json['default_room_auto_allocate'] != false,
      workingHours: _feedMap(json['working_hours']),
      maxDailySessions: _feedInt(json['max_daily_sessions']),
    );
  }
}

/// Demand source codes accepted by planning-run create.
abstract class PlanningDemandSources {
  static const waitlist = 'waitlist';
  static const carePlan = 'care_plan';
  static const planningRequest = 'planning_request';
  static const all = <String>[waitlist, carePlan, planningRequest];
}

class PlanningRequestData {
  const PlanningRequestData({
    required this.id,
    required this.clientId,
    required this.serviceId,
    required this.mode,
    required this.count,
    required this.preferredDays,
    required this.preferredTimeWindows,
    required this.preferredProviderId,
    required this.priority,
    required this.branchId,
    required this.status,
    required this.source,
    required this.note,
  });

  final int id;
  final int clientId;
  final int serviceId;
  final String mode;
  final int count;
  final List<int> preferredDays;
  final List<Map<String, dynamic>> preferredTimeWindows;
  final int? preferredProviderId;
  final int priority;
  final int? branchId;
  final String status;
  final String source;
  final String note;

  factory PlanningRequestData.fromJson(Map<String, dynamic> json) {
    final days = <int>[];
    final rawDays = json['preferred_days'];
    if (rawDays is List) {
      for (final d in rawDays) {
        final n = (d as num?)?.toInt();
        if (n != null) days.add(n);
      }
    }
    final windows = <Map<String, dynamic>>[];
    final rawWin = json['preferred_time_windows'];
    if (rawWin is List) {
      for (final w in rawWin) {
        if (w is Map) windows.add(Map<String, dynamic>.from(w));
      }
    }
    return PlanningRequestData(
      id: _feedInt(json['id']),
      clientId: _feedInt(json['client_id']),
      serviceId: _feedInt(json['service_id']),
      mode: _feedStr(json['mode'], fallback: 'in_person'),
      count: _feedInt(json['count'], 1),
      preferredDays: days,
      preferredTimeWindows: windows,
      preferredProviderId: _feedIntN(json['preferred_provider_id']),
      priority: _feedInt(json['priority']),
      branchId: _feedIntN(json['branch_id']),
      status: _feedStr(json['status'], fallback: 'open'),
      source: _feedStr(json['source']),
      note: _feedStr(json['note']),
    );
  }
}

class PlanningRunItemData {
  const PlanningRunItemData({
    required this.id,
    required this.runId,
    required this.demandType,
    required this.demandId,
    required this.demandRef,
    required this.clientId,
    required this.serviceId,
    required this.mode,
    required this.providerId,
    required this.startAt,
    required this.endAt,
    required this.resources,
    required this.status,
    required this.reason,
    required this.sessionIndex,
    required this.sessionCount,
    required this.groupKey,
    required this.priority,
    required this.bookingId,
  });

  final int id;
  final int runId;
  final String demandType;
  final int demandId;
  final String demandRef;
  final int clientId;
  final int serviceId;
  final String mode;
  final int? providerId;
  final String? startAt;
  final String? endAt;
  final List<int> resources;
  final String status;
  final String reason;
  final int sessionIndex;
  final int sessionCount;
  final String groupKey;
  final int priority;
  final int? bookingId;

  bool get isPlaced => status == 'placed';
  bool get isUnplaced => status == 'unplaced';

  int? get roomId => resources.isEmpty ? null : resources.first;

  factory PlanningRunItemData.fromJson(Map<String, dynamic> json) {
    final resources = <int>[];
    final raw = json['resources'];
    if (raw is List) {
      for (final r in raw) {
        final n = (r as num?)?.toInt();
        if (n != null && n > 0) resources.add(n);
      }
    }
    return PlanningRunItemData(
      id: _feedInt(json['id']),
      runId: _feedInt(json['run_id'] ?? json['run']),
      demandType: _feedStr(json['demand_type']),
      demandId: _feedInt(json['demand_id']),
      demandRef: _feedStr(json['demand_ref']),
      clientId: _feedInt(json['client_id']),
      serviceId: _feedInt(json['service_id']),
      mode: _feedStr(json['mode'], fallback: 'in_person'),
      providerId: _feedIntN(json['provider_id']),
      startAt: json['start_at']?.toString(),
      endAt: json['end_at']?.toString(),
      resources: resources,
      status: _feedStr(json['status'], fallback: 'unplaced'),
      reason: _feedStr(json['reason']),
      sessionIndex: _feedInt(json['session_index'], 1),
      sessionCount: _feedInt(json['session_count'], 1),
      groupKey: _feedStr(json['group_key']),
      priority: _feedInt(json['priority']),
      bookingId: _feedIntN(json['booking_id']),
    );
  }

  PlanningRunItemData copyWith({
    int? providerId,
    String? startAt,
    String? endAt,
    List<int>? resources,
    String? status,
    String? reason,
    int? bookingId,
  }) {
    return PlanningRunItemData(
      id: id,
      runId: runId,
      demandType: demandType,
      demandId: demandId,
      demandRef: demandRef,
      clientId: clientId,
      serviceId: serviceId,
      mode: mode,
      providerId: providerId ?? this.providerId,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      resources: resources ?? this.resources,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      sessionIndex: sessionIndex,
      sessionCount: sessionCount,
      groupKey: groupKey,
      priority: priority,
      bookingId: bookingId ?? this.bookingId,
    );
  }
}

class PlanningRunData {
  const PlanningRunData({
    required this.id,
    required this.branchId,
    required this.dateFrom,
    required this.dateTo,
    required this.status,
    required this.stats,
    required this.reservePercent,
    required this.publishedAt,
    required this.items,
  });

  final int id;
  final int? branchId;
  final String dateFrom;
  final String dateTo;
  final String status;
  final Map<String, dynamic> stats;
  final int reservePercent;
  final String? publishedAt;
  final List<PlanningRunItemData> items;

  bool get isDraft => status == 'draft';

  int get placedCount => _feedInt(stats['placed']);
  int get unplacedCount => _feedInt(stats['unplaced']);
  int get totalCount => _feedInt(stats['total'], items.length);
  int get usagePercent => _feedInt(stats['usage_percent']);

  factory PlanningRunData.fromJson(Map<String, dynamic> json) {
    final items = <PlanningRunItemData>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final row in rawItems) {
        if (row is Map) {
          items.add(
            PlanningRunItemData.fromJson(Map<String, dynamic>.from(row)),
          );
        }
      }
    }
    return PlanningRunData(
      id: _feedInt(json['id']),
      branchId: _feedIntN(json['branch_id']),
      dateFrom: _feedStr(json['date_from']),
      dateTo: _feedStr(json['date_to']),
      status: _feedStr(json['status'], fallback: 'draft'),
      stats: _feedMap(json['stats']),
      reservePercent: _feedInt(json['reserve_percent'], 20),
      publishedAt: json['published_at']?.toString(),
      items: items,
    );
  }

  PlanningRunData copyWith({
    String? status,
    Map<String, dynamic>? stats,
    List<PlanningRunItemData>? items,
    String? publishedAt,
  }) {
    return PlanningRunData(
      id: id,
      branchId: branchId,
      dateFrom: dateFrom,
      dateTo: dateTo,
      status: status ?? this.status,
      stats: stats ?? this.stats,
      reservePercent: reservePercent,
      publishedAt: publishedAt ?? this.publishedAt,
      items: items ?? this.items,
    );
  }
}

/// Target audience for suggestion card icons: مشاور / منبع / مراجع.
enum PlanningSuggestionTarget { provider, resource, client }

class PlanningSuggestionData {
  const PlanningSuggestionData({
    required this.id,
    required this.runId,
    required this.branchId,
    required this.dateFrom,
    required this.dateTo,
    required this.changeType,
    required this.payload,
    required this.explanationFa,
    required this.impact,
    required this.score,
    required this.rank,
    required this.status,
    required this.bottlenecksSnapshot,
  });

  final int id;
  final int? runId;
  final int? branchId;
  final String dateFrom;
  final String dateTo;
  final String changeType;
  final Map<String, dynamic> payload;
  final String explanationFa;
  final Map<String, dynamic> impact;
  final int score;
  final int rank;
  final String status;
  final Map<String, dynamic> bottlenecksSnapshot;

  int get placedDelta => _feedInt(impact['placed_delta']);
  int get placedBefore => _feedInt(impact['placed_before']);
  int get placedAfter => _feedInt(impact['placed_after']);
  double get utilizationBefore => _feedDouble(impact['utilization_before']);
  double get utilizationAfter => _feedDouble(impact['utilization_after']);
  List<Map<String, dynamic>> get placementDiff {
    final raw = impact['placement_diff'];
    if (raw is! List) return const [];
    return [
      for (final row in raw)
        if (row is Map) Map<String, dynamic>.from(row),
    ];
  }

  bool get isProposed => status == 'proposed';

  PlanningSuggestionTarget get target {
    switch (changeType) {
      case 'add_resource_to_group':
        return PlanningSuggestionTarget.resource;
      case 'enable_online':
      case 'widen_window':
      case 'assign_alt_provider':
        return PlanningSuggestionTarget.client;
      default:
        return PlanningSuggestionTarget.provider;
    }
  }

  factory PlanningSuggestionData.fromJson(Map<String, dynamic> json) {
    return PlanningSuggestionData(
      id: _feedInt(json['id']),
      runId: _feedIntN(json['run_id']),
      branchId: _feedIntN(json['branch_id']),
      dateFrom: _feedStr(json['date_from']),
      dateTo: _feedStr(json['date_to']),
      changeType: _feedStr(json['change_type']),
      payload: _feedMap(json['payload']),
      explanationFa: _feedStr(json['explanation_fa']),
      impact: _feedMap(json['impact']),
      score: _feedInt(json['score']),
      rank: _feedInt(json['rank']),
      status: _feedStr(json['status'], fallback: 'proposed'),
      bottlenecksSnapshot: _feedMap(json['bottlenecks_snapshot']),
    );
  }
}

class PlanningSuggestionsResult {
  const PlanningSuggestionsResult({
    required this.runId,
    required this.bottlenecks,
    required this.suggestions,
    this.emptyReason = '',
    this.errorId,
  });

  final int? runId;
  final Map<String, dynamic> bottlenecks;
  final List<PlanningSuggestionData> suggestions;
  final String emptyReason;
  final String? errorId;

  factory PlanningSuggestionsResult.fromJson(Map<String, dynamic> json) {
    final suggestions = <PlanningSuggestionData>[];
    final raw = json['suggestions'];
    if (raw is List) {
      for (final row in raw) {
        if (row is Map) {
          suggestions.add(
            PlanningSuggestionData.fromJson(Map<String, dynamic>.from(row)),
          );
        }
      }
    }
    final bn = _feedMap(json['bottlenecks']);
    final empty = _feedStr(
      json['empty_reason'] ?? bn['empty_reason'],
    );
    final errRaw = json['error_id'] ?? (json['errors'] is Map ? json['errors']['error_id'] : null);
    return PlanningSuggestionsResult(
      runId: _feedIntN(json['run_id']),
      bottlenecks: bn,
      suggestions: suggestions,
      emptyReason: empty,
      errorId: errRaw == null ? null : _feedStr(errRaw),
    );
  }
}

class PlanningChangeDraftData {
  const PlanningChangeDraftData({
    required this.id,
    required this.suggestionId,
    required this.changeType,
    required this.payload,
    required this.status,
    required this.approvedAt,
    required this.appliedRefs,
  });

  final int id;
  final int suggestionId;
  final String changeType;
  final Map<String, dynamic> payload;
  final String status;
  final String? approvedAt;
  final Map<String, dynamic> appliedRefs;

  factory PlanningChangeDraftData.fromJson(Map<String, dynamic> json) {
    return PlanningChangeDraftData(
      id: _feedInt(json['id']),
      suggestionId: _feedInt(json['suggestion_id']),
      changeType: _feedStr(json['change_type']),
      payload: _feedMap(json['payload']),
      status: _feedStr(json['status'], fallback: 'pending_approval'),
      approvedAt: json['approved_at']?.toString(),
      appliedRefs: _feedMap(json['applied_refs']),
    );
  }
}

class PlanningSuggestionApplyResult {
  const PlanningSuggestionApplyResult({
    required this.suggestion,
    required this.draft,
    required this.offerRerun,
    required this.autoApplied,
  });

  final PlanningSuggestionData suggestion;
  final PlanningChangeDraftData draft;
  final bool offerRerun;
  final bool autoApplied;

  factory PlanningSuggestionApplyResult.fromJson(Map<String, dynamic> json) {
    return PlanningSuggestionApplyResult(
      suggestion: PlanningSuggestionData.fromJson(
        Map<String, dynamic>.from(json['suggestion'] as Map? ?? const {}),
      ),
      draft: PlanningChangeDraftData.fromJson(
        Map<String, dynamic>.from(json['draft'] as Map? ?? const {}),
      ),
      offerRerun: json['offer_rerun'] != false,
      autoApplied: json['auto_applied'] == true,
    );
  }
}
