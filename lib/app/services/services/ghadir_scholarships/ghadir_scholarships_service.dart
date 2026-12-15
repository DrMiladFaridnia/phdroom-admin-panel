// GHX-04 · staff scholarship calls + application review (C-08).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirScholarshipsService {
  GhadirScholarshipsService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;
  static const _base = '/api/v1/organizations/';

  Future<List<Map<String, dynamic>>> listCalls({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}scholarships/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createCall({
    required int centerId,
    required int regionId,
    required int organizationId,
    required String title,
    String description = '',
    String kind = 'academic',
    String status = 'draft',
    num? amount,
    bool isPublic = true,
  }) async {
    final res = await _dio.post(
      '${_base}scholarships/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'organization_id': organizationId,
        'title': title,
        'description': description,
        'kind': kind,
        'status': status,
        'is_public': isPublic,
        if (amount != null) 'amount': amount,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> patchCall({
    required int id,
    required int centerId,
    required int regionId,
    required Map<String, dynamic> data,
  }) async {
    final res = await _dio.patch(
      '${_base}scholarships/$id/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: data,
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listApplications({
    required int callId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}scholarships/$callId/applications/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> setApplicationStatus({
    required int applicationId,
    required int centerId,
    required int regionId,
    required String status,
    String? note,
  }) async {
    final res = await _dio.post(
      '${_base}scholarship-applications/$applicationId/status/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'status': status,
        if (note != null) 'note': note,
      },
    );
    return apiMapPayload(res.data);
  }
}
