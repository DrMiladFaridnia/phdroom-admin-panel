// GW5-02 · staff API for StudentActivityRecord (under profiles menu).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirStudentActivityService {
  static const _base = 'api/v1/ghadir-student-activity/';
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> listStaff({
    required int centerId,
    required int regionId,
    String? status,
    String? domainCode,
  }) async {
    final res = await _dio.get(
      '${_base}staff/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (domainCode != null && domainCode.isNotEmpty) 'domain_code': domainCode,
      },
    );
    return apiListPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listDomains({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}staff/domains/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiListPayload(res.data);
  }
}
