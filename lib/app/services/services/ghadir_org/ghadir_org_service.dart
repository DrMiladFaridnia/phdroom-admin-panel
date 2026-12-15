// GW5-07 · N-01 staff API for organizational social need backlog (not feed).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirOrgService {
  static const _base = 'api/v1/ghadir-org/';
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> listNeeds({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final res = await _dio.get(
      '${_base}social-needs/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createNeed({
    required int centerId,
    required int regionId,
    required String title,
    required String category,
    String description = '',
    int priority = 2,
    bool submit = true,
  }) async {
    final res = await _dio.post(
      '${_base}social-needs/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {
        'title': title,
        'category': category,
        'description': description,
        'priority': priority,
        'submit': submit,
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

  Future<Map<String, dynamic>> transition({
    required int id,
    required int centerId,
    required int regionId,
    required String toStatus,
    String? staffNote,
  }) async {
    final res = await _dio.post(
      '${_base}social-needs/$id/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {
        'to_status': toStatus,
        if (staffNote != null) 'staff_note': staffNote,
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
