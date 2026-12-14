import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class SchedulingApiRepository implements SchedulingRepository {
  SchedulingApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  /// Envelope `{data: {...}}` or an already-unwrapped object.
  Map<String, dynamic> _object(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<ShiftData> createShift(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/shifts/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ShiftData.fromJson(_item(res));
  }

  @override
  Future<List<ShiftData>> bulkCreateWeeklyShifts(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/shifts/bulk-weekly/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ShiftData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<void> deleteShift(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/scheduling/shifts/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<AvailabilityExceptionData>> listExceptions({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/scheduling/exceptions/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => AvailabilityExceptionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<FreeSlotData>> listFreeSlots({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> query,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId), ...query};
    final res = await _dio.get(
      '/api/v1/scheduling/free-slots/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => FreeSlotData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ShiftData>> listShifts({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/scheduling/shifts/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ShiftData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ShiftData> patchShift(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/scheduling/shifts/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ShiftData.fromJson(_item(res));
  }

  @override
  Future<AvailabilityExceptionData> createException(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/exceptions/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return AvailabilityExceptionData.fromJson(_item(res));
  }

  @override
  Future<AvailabilityExceptionData> patchException(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/scheduling/exceptions/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return AvailabilityExceptionData.fromJson(_item(res));
  }

  @override
  Future<void> deleteException(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/scheduling/exceptions/$id/',
      queryParameters: _scope(centerId, regionId),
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
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      'date_from': dateFrom,
      'date_to': dateTo,
      'include_online': includeOnline ? '1' : '0',
      if (branchId != null) 'branch_id': branchId,
    };
    final res = await _dio.get(
      '/api/v1/scheduling/calendar-feed/',
      queryParameters: params,
    );
    return CalendarFeedData.fromJson(_object(res));
  }

  @override
  Future<String> getCalendarFeedVersion({
    required int centerId,
    required int regionId,
    required String dateFrom,
    required String dateTo,
    int? branchId,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      'date_from': dateFrom,
      'date_to': dateTo,
      if (branchId != null) 'branch_id': branchId,
    };
    final res = await _dio.get(
      '/api/v1/scheduling/calendar-feed/version/',
      queryParameters: params,
    );
    final data = _object(res);
    return data['version']?.toString() ?? '';
  }

  @override
  Future<SchedulingSettingsData> getSchedulingSettings({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/scheduling/settings/',
      queryParameters: _scope(centerId, regionId),
    );
    return SchedulingSettingsData.fromJson(_object(res));
  }

  @override
  Future<SchedulingSettingsData> patchSchedulingSettings(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/scheduling/settings/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SchedulingSettingsData.fromJson(_object(res));
  }

  @override
  Future<PlanningRequestData> createPlanningRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/planning-requests/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRequestData.fromJson(_item(res));
  }

  @override
  Future<PlanningRunData> createPlanningRun(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/planning-runs/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRunData.fromJson(_item(res));
  }

  @override
  Future<PlanningRunData> getPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/scheduling/planning-runs/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRunData.fromJson(_item(res));
  }

  @override
  Future<PlanningRunItemData> patchPlanningRunItem(
    int runId,
    int itemId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/scheduling/planning-runs/$runId/items/$itemId/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRunItemData.fromJson(_item(res));
  }

  @override
  Future<PlanningRunData> publishPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/planning-runs/$id/publish/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRunData.fromJson(_item(res));
  }

  @override
  Future<PlanningRunData> discardPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/planning-runs/$id/discard/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningRunData.fromJson(_item(res));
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
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (runId != null) 'run': runId,
      if (branchId != null) 'branch': branchId,
      if (dateFrom != null) 'from': dateFrom,
      if (dateTo != null) 'to': dateTo,
      if (refresh) 'refresh': '1',
      if (topN != null) 'top_n': topN,
    };
    final res = await _dio.get(
      '/api/v1/scheduling/suggestions/',
      queryParameters: params,
    );
    return PlanningSuggestionsResult.fromJson(_object(res));
  }

  @override
  Future<PlanningSuggestionApplyResult> applyPlanningSuggestion(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/scheduling/suggestions/$id/apply/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return PlanningSuggestionApplyResult.fromJson(_object(res));
  }
}
