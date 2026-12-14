import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class CarePlansApiRepository implements CarePlansRepository {
  CarePlansApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/care-plans/";

  Map<String, dynamic> _scope(
    int centerId,
    int regionId, [
    Map<String, dynamic>? extra,
  ]) =>
      {
        "center_id": centerId,
        "region_id": regionId,
        if (extra != null) ...extra,
      };

  dynamic _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic> && raw.containsKey("data")) {
      return raw["data"];
    }
    return raw;
  }

  @override
  Future<List<CarePlan>> listPlans({
    required int centerId,
    required int regionId,
    int? caseId,
  }) async {
    final res = await _dio.get<dynamic>(
      _base,
      queryParameters: _scope(
        centerId,
        regionId,
        caseId != null ? {"case_id": caseId} : null,
      ),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => CarePlan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<CarePlan> getPlan({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    final res = await _dio.get<dynamic>(
      "$_base$planId/",
      queryParameters: _scope(centerId, regionId),
    );
    return CarePlan.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CarePlan> createPlan({
    required int centerId,
    required int regionId,
    required int caseId,
    required String title,
    String status = "active",
    String? periodStart,
    String? periodEnd,
    String periodLabel = "",
    String clinicalSummary = "",
    String techniques = "",
    String frequency = "",
    int plannedSessions = 0,
    int sessionsDone = 0,
    int? remainingSessions,
    int? serviceId,
    int? preferredProviderId,
    String deliveryMode = "",
    List<String> goals = const [],
  }) async {
    final res = await _dio.post<dynamic>(
      _base,
      queryParameters: _scope(centerId, regionId),
      data: {
        "case_id": caseId,
        "title": title,
        "status": status,
        if (periodStart != null) "period_start": periodStart,
        if (periodEnd != null) "period_end": periodEnd,
        "period_label": periodLabel,
        "clinical_summary": clinicalSummary,
        "techniques": techniques,
        "frequency": frequency,
        "planned_sessions": plannedSessions,
        "sessions_done": sessionsDone,
        if (remainingSessions != null) "remaining_sessions": remainingSessions,
        if (serviceId != null) "service_id": serviceId,
        if (preferredProviderId != null)
          "preferred_provider_id": preferredProviderId,
        "delivery_mode": deliveryMode,
        if (goals.isNotEmpty) "goals": goals,
      },
    );
    return CarePlan.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CarePlan> updatePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String? title,
    String? status,
    String? periodStart,
    String? periodEnd,
    String? periodLabel,
    String? clinicalSummary,
    String? techniques,
    String? frequency,
    int? plannedSessions,
    int? sessionsDone,
    int? remainingSessions,
    int? serviceId,
    int? preferredProviderId,
    String? deliveryMode,
  }) async {
    final res = await _dio.patch<dynamic>(
      "$_base$planId/",
      queryParameters: _scope(centerId, regionId),
      data: {
        if (title != null) "title": title,
        if (status != null) "status": status,
        if (periodStart != null) "period_start": periodStart,
        if (periodEnd != null) "period_end": periodEnd,
        if (periodLabel != null) "period_label": periodLabel,
        if (clinicalSummary != null) "clinical_summary": clinicalSummary,
        if (techniques != null) "techniques": techniques,
        if (frequency != null) "frequency": frequency,
        if (plannedSessions != null) "planned_sessions": plannedSessions,
        if (sessionsDone != null) "sessions_done": sessionsDone,
        if (remainingSessions != null) "remaining_sessions": remainingSessions,
        if (serviceId != null) "service_id": serviceId,
        if (preferredProviderId != null)
          "preferred_provider_id": preferredProviderId,
        if (deliveryMode != null) "delivery_mode": deliveryMode,
      },
    );
    return CarePlan.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CarePlan> closePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String note = "",
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$planId/close/",
      queryParameters: _scope(centerId, regionId),
      data: {"note": note},
    );
    return CarePlan.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CarePlan> scheduleSessions({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$planId/schedule-sessions/",
      queryParameters: _scope(centerId, regionId),
      data: const {},
    );
    return CarePlan.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<List<CareGoal>> listGoals({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    final res = await _dio.get<dynamic>(
      "$_base$planId/goals/",
      queryParameters: _scope(centerId, regionId),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => CareGoal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<CareGoal> createGoal({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String description,
    bool isClinical = true,
    bool visibleToClient = false,
    int progress = 0,
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$planId/goals/",
      queryParameters: _scope(centerId, regionId),
      data: {
        "title": title,
        "description": description,
        "is_clinical": isClinical,
        "visible_to_client": visibleToClient,
        "progress": progress,
      },
    );
    return CareGoal.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CareGoal> updateGoal({
    required int centerId,
    required int regionId,
    required int planId,
    required int goalId,
    String? title,
    String? description,
    int? progress,
    String? status,
    bool? visibleToClient,
  }) async {
    final res = await _dio.patch<dynamic>(
      "$_base$planId/goals/$goalId/",
      queryParameters: _scope(centerId, regionId),
      data: {
        if (title != null) "title": title,
        if (description != null) "description": description,
        if (progress != null) "progress": progress,
        if (status != null) "status": status,
        if (visibleToClient != null) "visible_to_client": visibleToClient,
      },
    );
    return CareGoal.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<List<CareHomework>> listPlanHomework({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    final res = await _dio.get<dynamic>(
      "$_base$planId/homework/",
      queryParameters: _scope(centerId, regionId),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => CareHomework.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<CareHomework>> listTherapistHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final res = await _dio.get<dynamic>(
      "${_base}homework/",
      queryParameters: _scope(
        centerId,
        regionId,
        status != null && status.isNotEmpty ? {"status": status} : null,
      ),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => CareHomework.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<CareHomework>> listMyHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final res = await _dio.get<dynamic>(
      "${_base}my-homework/",
      queryParameters: _scope(
        centerId,
        regionId,
        status != null && status.isNotEmpty ? {"status": status} : null,
      ),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => CareHomework.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<CareHomework> createHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String body,
    String therapistNote = "",
    String? dueAt,
    int? sessionId,
    bool visibleToClient = true,
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$planId/homework/",
      queryParameters: _scope(centerId, regionId),
      data: {
        "title": title,
        "body": body,
        "therapist_note": therapistNote,
        if (dueAt != null) "due_at": dueAt,
        if (sessionId != null) "session_id": sessionId,
        "visible_to_client": visibleToClient,
      },
    );
    return CareHomework.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<CareHomework> completeHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required int homeworkId,
    String? clientResponse,
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$planId/homework/$homeworkId/complete/",
      queryParameters: _scope(centerId, regionId),
      data: {
        if (clientResponse != null) "client_response": clientResponse,
      },
    );
    return CareHomework.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }
}
