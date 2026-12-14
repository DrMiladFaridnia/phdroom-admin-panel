import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ClinicalSupervisionApiRepository
    implements ClinicalSupervisionRepository {
  ClinicalSupervisionApiRepository(this._dio);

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

  Map<String, dynamic> _map(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<SupervisionAssignmentData>> listAssignments({
    required int centerId,
    required int regionId,
    bool mine = true,
    int? caseId,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (mine) 'mine': '1',
      if (caseId != null) 'case_id': caseId,
    };
    final res = await _dio.get(
      '/api/v1/clinical-supervision/assignments/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => SupervisionAssignmentData.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<SupervisionAssignmentData> createAssignment({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/clinical-supervision/assignments/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SupervisionAssignmentData.fromJson(_map(res));
  }

  @override
  Future<List<int>> supervisedCaseIds({
    required int centerId,
    required int regionId,
    required String reasonCode,
  }) async {
    final data = await _supervisedPayload(
      centerId: centerId,
      regionId: regionId,
      reasonCode: reasonCode,
    );
    final ids = data['case_ids'];
    if (ids is List) {
      return ids.whereType<num>().map((e) => e.toInt()).toList();
    }
    return const [];
  }

  @override
  Future<List<SupervisedCaseData>> supervisedCases({
    required int centerId,
    required int regionId,
    required String reasonCode,
  }) async {
    final data = await _supervisedPayload(
      centerId: centerId,
      regionId: regionId,
      reasonCode: reasonCode,
    );
    final cases = data['cases'];
    if (cases is List) {
      return cases
          .whereType<Map>()
          .map(
            (e) => SupervisedCaseData.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> _supervisedPayload({
    required int centerId,
    required int regionId,
    required String reasonCode,
  }) async {
    final res = await _dio.get(
      '/api/v1/clinical-supervision/cases/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'reason_code': reasonCode,
      },
    );
    return _map(res);
  }

  @override
  Future<List<SupervisionFeedbackData>> listFeedback({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (assignmentId != null) 'assignment_id': assignmentId,
      if (caseId != null) 'case_id': caseId,
      if (reasonCode != null && reasonCode.isNotEmpty) 'reason_code': reasonCode,
    };
    final res = await _dio.get(
      '/api/v1/clinical-supervision/feedback/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => SupervisionFeedbackData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<SupervisionFeedbackData> createFeedback({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/clinical-supervision/feedback/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SupervisionFeedbackData.fromJson(_map(res));
  }

  @override
  Future<List<SupervisionSessionData>> listSessions({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (assignmentId != null) 'assignment_id': assignmentId,
      if (caseId != null) 'case_id': caseId,
      if (reasonCode != null && reasonCode.isNotEmpty) 'reason_code': reasonCode,
    };
    final res = await _dio.get(
      '/api/v1/clinical-supervision/sessions/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => SupervisionSessionData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<SupervisionSessionData> createSession({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/clinical-supervision/sessions/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SupervisionSessionData.fromJson(_map(res));
  }
}
