// lib/services/services/permission_cache_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class PermissionCacheService {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> getUserPermissions({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        '/access/user-permissions/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
        options: Options(
          // جلوگیری از اسپینر بی‌پایان در صورت کند بودن سرور
          receiveTimeout: const Duration(seconds: 20),
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;

        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            return {'success': true, 'data': data['data']};
          }
          return {'success': true, 'data': data};
        }

        return {'success': false, 'error': 'ساختار پاسخ نامعتبر'};
      }

      return {
        'success': false,
        'error': 'خطا در دریافت دسترسی‌ها',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  dynamic _extractErrorData(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('errors')) return data;
        if (data.containsKey('detail')) return data['detail'];
        if (data.containsKey('message')) return data['message'];
        if (data.containsKey('error')) return data['error'];
        return data;
      }
      return data;
    }
    return e.message ?? 'خطا در ارتباط با سرور';
  }
}
