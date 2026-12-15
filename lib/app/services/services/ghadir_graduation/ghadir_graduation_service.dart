// GW5-01 · staff API for GraduationCase (under support menu).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirGraduationService {
  static const _base = 'api/v1/ghadir-graduation/';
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
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> advance({
    required int id,
    required int centerId,
    required int regionId,
    required String toStatus,
    String staffNote = '',
    bool? financeCleared,
    String financeNote = '',
    List<dynamic>? deficiencies,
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
        if (financeCleared != null) 'finance_cleared': financeCleared,
        if (financeNote.isNotEmpty) 'finance_note': financeNote,
        if (deficiencies != null) 'deficiencies': deficiencies,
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
