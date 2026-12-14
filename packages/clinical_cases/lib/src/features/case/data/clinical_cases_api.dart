import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class ClinicalCasesApiRepository implements ClinicalCasesRepository {
  ClinicalCasesApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId, {String? reasonCode}) {
    final q = <String, dynamic>{
      "center_id": centerId,
      "region_id": regionId,
    };
    if (reasonCode != null && reasonCode.isNotEmpty) {
      q["reason_code"] = reasonCode;
    }
    return q;
  }

  /// Host [ResponseInterceptor] unwraps `{success,data}` → payload.
  /// Accept both the raw envelope and the already-unwrapped body.
  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is List) return data;
    if (data is Map) {
      final inner = data["data"];
      if (inner is Map) {
        final nested = inner["results"];
        if (nested is List) return nested;
      }
      if (inner is List) return inner;
      final results = data["results"];
      if (results is List) return results;
    }
    return const [];
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<List<ClinicalCaseData>> listCases({
    required int centerId,
    required int regionId,
    int? clientId,
    String? status,
    bool? activeOnly,
    String? q,
  }) async {
    final qp = _scope(centerId, regionId);
    if (clientId != null && clientId > 0) qp["client_id"] = clientId;
    if (status != null && status.isNotEmpty) qp["status"] = status;
    if (activeOnly == true) qp["active"] = "1";
    if (q != null && q.trim().isNotEmpty) qp["q"] = q.trim();
    final res = await _dio.get(
      "/api/v1/clinical-cases/",
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ClinicalCaseData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ClinicalCaseData> patchCase(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.patch(
      "/api/v1/clinical-cases/$id/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<ClinicalCaseData> openFromIntake(
    int intakeId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/",
      data: {"intake_id": intakeId},
      queryParameters: _scope(centerId, regionId),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<ClinicalCaseData> openFromClient(
    int clientId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/",
      data: {"client_id": clientId},
      queryParameters: _scope(centerId, regionId),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<ClinicalCaseData> openFromFormResponse(
    int formResponseId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/",
      data: {"form_response_id": formResponseId},
      queryParameters: _scope(centerId, regionId),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<CaseTimelinePage> listTimeline(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    int page = 1,
    int pageSize = 40,
    List<String>? types,
  }) async {
    final qp = _scope(centerId, regionId, reasonCode: reasonCode);
    qp["page"] = page;
    qp["page_size"] = pageSize;
    if (types != null && types.isNotEmpty) {
      qp["types"] = types.join(",");
    }
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/timeline/",
      queryParameters: qp,
    );
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return CaseTimelinePage.fromJson(
        Map<String, dynamic>.from(data["data"] as Map),
      );
    }
    // Legacy flat-list fallback.
    final legacy = _list(res)
        .whereType<Map>()
        .map((e) => CaseTimelineEventData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return CaseTimelinePage(
      results: legacy,
      count: legacy.length,
      totalPages: 1,
      currentPage: 1,
      hasNext: false,
      hasPrevious: false,
    );
  }

  @override
  Future<ClinicalCaseData> getCase(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$id/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<List<CaseMemberData>> listMembers(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/members/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CaseMemberData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CaseMemberData> addMember(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/members/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CaseMemberData.fromJson(_data(res));
  }

  @override
  Future<CaseMemberData> revokeMember(
    int caseId,
    int memberId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/members/$memberId/revoke/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CaseMemberData.fromJson(_data(res));
  }

  @override
  Future<ClinicalCaseData> transition(
    int caseId,
    String toStatus, {
    required int centerId,
    required int regionId,
    String reasonCode = "",
    String note = "",
    String? holdUntil,
    String? destinationType,
    int? destinationId,
    String? destinationLabel,
    String? handoverNote,
    String? closingSummary,
    bool? cancelFutureSessions,
    bool? leaveUnpaidOpen,
    Map<String, dynamic>? extras,
  }) async {
    final body = <String, dynamic>{
      "to_status": toStatus,
      "reason_code": reasonCode,
      "note": note,
    };
    if (holdUntil != null && holdUntil.isNotEmpty) {
      body["hold_until"] = holdUntil;
    }
    if (destinationType != null && destinationType.isNotEmpty) {
      body["destination_type"] = destinationType;
    }
    if (destinationId != null) body["destination_id"] = destinationId;
    if (destinationLabel != null && destinationLabel.isNotEmpty) {
      body["destination_label"] = destinationLabel;
    }
    if (handoverNote != null && handoverNote.isNotEmpty) {
      body["handover_note"] = handoverNote;
    }
    if (closingSummary != null && closingSummary.isNotEmpty) {
      body["closing_summary"] = closingSummary;
    }
    if (cancelFutureSessions != null) {
      body["cancel_future_sessions"] = cancelFutureSessions;
    }
    if (leaveUnpaidOpen != null) {
      body["leave_unpaid_open"] = leaveUnpaidOpen;
    }
    if (extras != null) body.addAll(extras);
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/transition/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<ClinicalCaseData> assignCounselor(
    int caseId, {
    required int userId,
    required String reason,
    String? note,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/assign-counselor/",
      data: {
        "user_id": userId,
        "reason": reason,
        if (note != null) "note": note,
      },
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalCaseData.fromJson(_data(res));
  }

  @override
  Future<CloseImpactData> closeImpact(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/close-impact/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CloseImpactData.fromJson(_data(res));
  }

  @override
  Future<List<CasePartyData>> listParties(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/parties/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CasePartyData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CasePartyData> addParty(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/parties/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CasePartyData.fromJson(_data(res));
  }

  @override
  Future<CasePartyData> patchParty(
    int caseId,
    int partyId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.patch(
      "/api/v1/clinical-cases/$caseId/parties/$partyId/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CasePartyData.fromJson(_data(res));
  }

  @override
  Future<CasePartyData> removeParty(
    int caseId,
    int partyId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/parties/$partyId/remove/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CasePartyData.fromJson(_data(res));
  }

  @override
  Future<CaseMyViewData> myView(
    int caseId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/my-view/",
      queryParameters: _scope(centerId, regionId),
    );
    return CaseMyViewData.fromJson(_data(res));
  }

  @override
  Future<List<StaffLookup>> listStaff({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/lookups/staff/",
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => StaffLookup.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.userId > 0 && e.fullName.isNotEmpty)
        .toList();
  }

  Future<({List<PersonLookup> clients, List<PersonLookup> managed})> listPeople({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/lookups/people/",
      queryParameters: _scope(centerId, regionId),
    );
    final data = _data(res);
    final clientsRaw = data["clients"];
    final managedRaw = data["managed_persons"];
    final clients = clientsRaw is List
        ? clientsRaw
            .whereType<Map>()
            .map((e) => PersonLookup.client(Map<String, dynamic>.from(e)))
            .where((e) => e.id > 0 && e.fullName.isNotEmpty)
            .toList()
        : <PersonLookup>[];
    final managed = managedRaw is List
        ? managedRaw
            .whereType<Map>()
            .map((e) => PersonLookup.managed(Map<String, dynamic>.from(e)))
            .where((e) => e.id > 0 && e.fullName.isNotEmpty)
            .toList()
        : <PersonLookup>[];
    return (clients: clients, managed: managed);
  }

  @override
  Future<List<CasePartyNoteData>> listPartyNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/party-notes/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CasePartyNoteData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CasePartyNoteData> createPartyNote(
    int caseId, {
    required int subjectPartyId,
    required String body,
    bool confidential = true,
    List<int> visibleToPartyIds = const [],
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/party-notes/",
      data: {
        "subject_party_id": subjectPartyId,
        "body": body,
        "confidential": confidential,
        "visible_to_party_ids": visibleToPartyIds,
      },
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return CasePartyNoteData.fromJson(_data(res));
  }
}
