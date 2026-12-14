import 'package:flutter_test/flutter_test.dart';
import 'package:scheduling/scheduling.dart';

class _FakeSchedulingRepository implements SchedulingRepository {
  @override
  Future<ShiftData> createShift(Map<String, dynamic> body, {required int centerId, required int regionId}) async {
    return ShiftData(
      id: 1,
      ownerType: 'provider',
      ownerId: 5,
      weekday: 1,
      startDate: null,
      endDate: null,
      startTime: '09:00:00',
      endTime: '10:00:00',
      isActive: true,
    );
  }

  @override
  Future<List<ShiftData>> bulkCreateWeeklyShifts(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return [
      ShiftData(
        id: 10,
        ownerType: 'provider',
        ownerId: 5,
        weekday: 0,
        startDate: '2026-03-01',
        endDate: '2026-03-31',
        startTime: '09:00:00',
        endTime: '13:00:00',
        isActive: true,
      ),
    ];
  }

  @override
  Future<AvailabilityExceptionData> createException(Map<String, dynamic> body, {required int centerId, required int regionId}) async {
    return const AvailabilityExceptionData(
      id: 1,
      ownerType: 'provider',
      ownerId: 5,
      kind: 'block',
      date: '2026-12-01',
      startDate: null,
      endDate: null,
      startTime: '09:00:00',
      endTime: '10:00:00',
      reason: '',
      isActive: true,
    );
  }

  @override
  Future<AvailabilityExceptionData> patchException(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return AvailabilityExceptionData(
      id: id,
      ownerType: 'provider',
      ownerId: 5,
      kind: (body['kind'] as String?) ?? 'block',
      date: body['date'] as String? ?? '2026-12-01',
      startDate: body['start_date'] as String?,
      endDate: body['end_date'] as String?,
      startTime: body['start_time'] as String?,
      endTime: body['end_time'] as String?,
      reason: (body['reason'] as String?) ?? '',
      isActive: body['is_active'] != false,
    );
  }

  @override
  Future<void> deleteException(int id, {required int centerId, required int regionId}) async {}

  @override
  Future<void> deleteShift(int id, {required int centerId, required int regionId}) async {}

  @override
  Future<List<AvailabilityExceptionData>> listExceptions({required int centerId, required int regionId}) async {
    return const [];
  }

  @override
  Future<List<FreeSlotData>> listFreeSlots({required int centerId, required int regionId, required Map<String, dynamic> query}) async {
    return const [FreeSlotData(start: '2026-12-01T09:00:00', end: '2026-12-01T09:30:00')];
  }

  @override
  Future<List<ShiftData>> listShifts({required int centerId, required int regionId}) async {
    return const [];
  }

  @override
  Future<ShiftData> patchShift(int id, Map<String, dynamic> body, {required int centerId, required int regionId}) async {
    return ShiftData(
      id: id,
      ownerType: 'provider',
      ownerId: 5,
      weekday: 1,
      startDate: null,
      endDate: null,
      startTime: '09:00:00',
      endTime: '10:00:00',
      isActive: false,
    );
  }

  @override
  Future<CalendarFeedData> listCalendarFeed({
    required int centerId,
    required int regionId,
    required String dateFrom,
    required String dateTo,
    int? branchId,
    bool includeOnline = true,
  }) async {
    return CalendarFeedData.fromJson(const {
      'date_from': '2026-12-01',
      'date_to': '2026-12-01',
      'buffer_minutes': 10,
      'appointments': [
        {
          'id': 3,
          'title': 'نوبت',
          'start_at': '2026-12-01T09:00:00',
          'end_at': '2026-12-01T09:50:00',
          'client_name': 'مراجع نمونه',
          'session': {'package_label': 'جلسه ۱ از ۴', 'consent_ok': true},
        },
      ],
      'workshops': [],
      'blocks': [],
      'shifts': [],
      'busy_days': ['2026-12-01'],
      'busy_day_counts': {'2026-12-01': 1},
    });
  }

  @override
  Future<String> getCalendarFeedVersion({
    required int centerId,
    required int regionId,
    required String dateFrom,
    required String dateTo,
    int? branchId,
  }) async {
    return '2026-12-01T00:00:00:1';
  }

  @override
  Future<SchedulingSettingsData> getSchedulingSettings({
    required int centerId,
    required int regionId,
  }) async {
    return const SchedulingSettingsData(
      interSessionBufferMinutes: 10,
      defaultRoomAutoAllocate: true,
      workingHours: {},
      maxDailySessions: 0,
    );
  }

  @override
  Future<SchedulingSettingsData> patchSchedulingSettings(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return SchedulingSettingsData(
      interSessionBufferMinutes: (body['inter_session_buffer_minutes'] as num?)?.toInt() ?? 0,
      defaultRoomAutoAllocate: body['default_room_auto_allocate'] != false,
      workingHours: const {},
      maxDailySessions: (body['max_daily_sessions'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<PlanningRequestData> createPlanningRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return PlanningRequestData.fromJson({
      'id': 1,
      ...body,
      'status': 'open',
      'source': body['source'] ?? 'reception',
      'note': body['note'] ?? '',
      'preferred_days': body['preferred_days'] ?? const [],
      'preferred_time_windows': body['preferred_time_windows'] ?? const [],
      'priority': body['priority'] ?? 0,
    });
  }

  @override
  Future<PlanningRunData> createPlanningRun(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return PlanningRunData.fromJson({
      'id': 9,
      'branch_id': body['branch_id'],
      'date_from': body['date_from'],
      'date_to': body['date_to'],
      'status': 'draft',
      'stats': {'placed': 1, 'unplaced': 0, 'total': 1, 'usage_percent': 12},
      'reserve_percent': body['reserve_percent'] ?? 20,
      'items': [
        {
          'id': 1,
          'run_id': 9,
          'demand_type': 'planning_request',
          'demand_id': 1,
          'demand_ref': 'planning_request:1',
          'client_id': 2,
          'service_id': 3,
          'mode': 'in_person',
          'provider_id': 5,
          'start_at': '${body['date_from']}T09:00:00',
          'end_at': '${body['date_from']}T09:50:00',
          'resources': [7],
          'status': 'placed',
          'reason': '',
          'session_index': 1,
          'session_count': 1,
          'group_key': 'planning_request:1',
          'priority': 0,
        },
      ],
    });
  }

  @override
  Future<PlanningRunData> getPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return createPlanningRun(
      {'date_from': '2026-12-01', 'date_to': '2026-12-07'},
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<PlanningRunItemData> patchPlanningRunItem(
    int runId,
    int itemId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    return PlanningRunItemData.fromJson({
      'id': itemId,
      'run_id': runId,
      'demand_type': 'planning_request',
      'demand_id': 1,
      'demand_ref': 'planning_request:1',
      'client_id': 2,
      'service_id': 3,
      'mode': body['mode'] ?? 'in_person',
      'provider_id': body['provider_id'] ?? 5,
      'start_at': body['start_at'] ?? '2026-12-01T09:00:00',
      'end_at': body['end_at'] ?? '2026-12-01T09:50:00',
      'resources': body['resources'] ?? [7],
      'status': body['status'] ?? 'placed',
      'reason': '',
      'session_index': 1,
      'session_count': 1,
      'group_key': 'planning_request:1',
      'priority': 0,
    });
  }

  @override
  Future<PlanningRunData> publishPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final run = await getPlanningRun(id, centerId: centerId, regionId: regionId);
    return run.copyWith(status: 'published');
  }

  @override
  Future<PlanningRunData> discardPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final run = await getPlanningRun(id, centerId: centerId, regionId: regionId);
    return run.copyWith(status: 'discarded');
  }

  @override
  Future<PlanningSuggestionsResult> listPlanningSuggestions({
    required int centerId,
    required int regionId,
    int? runId,
    int? branchId,
    String? dateFrom,
    String? dateTo,
    bool refresh = false,
    int? topN,
  }) async {
    return PlanningSuggestionsResult.fromJson({
      'run_id': runId ?? 9,
      'bottlenecks': {
        'providers': [
          {'provider_id': 5, 'utilization_percent': 95},
        ],
        'unplaced_by_reason': {'جای خالی مناسب یافت نشد': 2},
      },
      'suggestions': [
        {
          'id': 1,
          'run_id': runId ?? 9,
          'branch_id': branchId,
          'date_from': dateFrom ?? '2026-12-01',
          'date_to': dateTo ?? '2026-12-01',
          'change_type': 'add_shift',
          'payload': {
            'provider_id': 5,
            'weekday': 1,
            'start_time': '16:00',
            'end_time': '20:00',
          },
          'explanation_fa':
              'اگر شیفت سه‌شنبه ۱۶–۲۰ به دکتر X اضافه شود، ۵ درخواست بیشتر چیده می‌شود',
          'impact': {
            'placed_delta': 5,
            'placed_before': 3,
            'placed_after': 8,
            'utilization_before': 95,
            'utilization_after': 70,
            'affected_providers': [5],
            'affected_clients': [2, 3],
          },
          'score': 500,
          'rank': 1,
          'status': 'proposed',
          'bottlenecks_snapshot': const {},
        },
      ],
    });
  }

  @override
  Future<PlanningSuggestionApplyResult> applyPlanningSuggestion(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final listed = await listPlanningSuggestions(
      centerId: centerId,
      regionId: regionId,
      runId: 9,
    );
    return PlanningSuggestionApplyResult(
      suggestion: listed.suggestions.first,
      draft: PlanningChangeDraftData.fromJson({
        'id': 11,
        'suggestion_id': id,
        'change_type': 'add_shift',
        'payload': listed.suggestions.first.payload,
        'status': 'pending_approval',
        'applied_refs': const {},
      }),
      offerRerun: true,
      autoApplied: false,
    );
  }
}

void main() {
  test('fake repository returns deterministic slot', () async {
    final repo = _FakeSchedulingRepository();
    final slots = await repo.listFreeSlots(
      centerId: 1,
      regionId: 1,
      query: const {'owner_type': 'provider', 'owner_id': 5},
    );
    expect(slots.single.start, '2026-12-01T09:00:00');
  });

  test('calendar feed parses appointments and busy days', () async {
    final feed = await _FakeSchedulingRepository().listCalendarFeed(
      centerId: 1,
      regionId: 1,
      dateFrom: '2026-12-01',
      dateTo: '2026-12-01',
    );
    expect(feed.bufferMinutes, 10);
    expect(feed.appointments.single.clientName, 'مراجع نمونه');
    expect(feed.appointments.single.packageLabel, 'جلسه ۱ از ۴');
    expect(feed.busyDays, ['2026-12-01']);
  });

  test('planning suggestions parse Persian impact explanation', () async {
    final repo = _FakeSchedulingRepository();
    final result = await repo.listPlanningSuggestions(
      centerId: 1,
      regionId: 1,
      runId: 9,
    );
    expect(result.suggestions.single.placedDelta, 5);
    expect(result.suggestions.single.explanationFa.contains('دکتر X'), isTrue);

    final applied = await repo.applyPlanningSuggestion(
      1,
      centerId: 1,
      regionId: 1,
    );
    expect(applied.autoApplied, isFalse);
    expect(applied.offerRerun, isTrue);
    expect(applied.draft.status, 'pending_approval');
  });
}
