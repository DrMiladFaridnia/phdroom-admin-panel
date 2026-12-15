// GHX-02 · staff employers API (Organization.org_kind=employer).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirEmployersService {
  GhadirEmployersService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<List<Map<String, dynamic>>> listEmployers({
    required int centerId,
    required int regionId,
    String approvalStatus = '',
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/employers/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (approvalStatus.isNotEmpty) 'approval_status': approvalStatus,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> approve({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/employers/$id/approve/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> reject({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/employers/$id/reject/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listOpportunities({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/employers/$id/opportunities/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiListPayload(res.data);
  }
}
