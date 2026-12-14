// GW3-08 · staff API for AdminServiceRequest (under support menu).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirRequestsService {
  static const _base = 'api/v1/ghadir-requests/';
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> listStaff({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final res = await _dio.get(
      '${_base}staff/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      final results = data['data']['results'];
      if (results is List) {
        return results
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  Future<Map<String, dynamic>> transition({
    required int id,
    required int centerId,
    required int regionId,
    required String toStatus,
    String staffNote = '',
  }) async {
    final res = await _dio.post(
      '${_base}staff/$id/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {
        'to_status': toStatus,
        if (staffNote.isNotEmpty) 'staff_note': staffNote,
      },
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    throw DioException(
      requestOptions: res.requestOptions,
      message: 'پاسخ نامعتبر',
    );
  }
}
