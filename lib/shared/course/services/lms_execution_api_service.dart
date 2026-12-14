// GW2-01 · حضور / تکلیف / آفلاین — API reuse منوی /course/courses موجود
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class LmsExecutionApiService {
  LmsExecutionApiService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> listGeofences({int? courseId}) async {
    try {
      final response = await _dio.get(
        '/course/attendance-geofences/',
        queryParameters: {
          if (courseId != null) 'course_id': courseId,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': _asList(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  Future<Map<String, dynamic>> createGeofence(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post(
        '/course/attendance-geofences/',
        data: payload,
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': data is Map ? (data['data'] ?? data) : data};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  List<dynamic> _asList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      if (data['results'] is List) return data['results'] as List;
      if (data['data'] is List) return data['data'] as List;
    }
    return const [];
  }

  bool _ok(dynamic data) {
    if (data == null) return true;
    if (data is Map && data.containsKey('success')) return data['success'] == true;
    return true;
  }

  Map<String, dynamic> _fail(DioException e) => {
        'success': false,
        'error': e.response?.data?.toString() ?? e.message ?? 'network',
      };
}
