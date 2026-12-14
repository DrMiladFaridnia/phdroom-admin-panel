// lib/app/services/services/center_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';

class CenterService {
  final Dio _dio = ApiClient().dio;

  // ============================================================
  // 📌 Helper برای استخراج پیام خطا از DioException
  // ============================================================
  dynamic _extractErrorData(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic>) {
        // اگر errors وجود داشت، کل Map را برگردان
        if (data.containsKey('errors')) {
          return data;
        }
        if (data.containsKey('detail')) {
          return data['detail'];
        }
        if (data.containsKey('message')) {
          return data['message'];
        }
        if (data.containsKey('error')) {
          return data['error'];
        }
        return data;
      }
      return data;
    }
    return e.message ?? 'خطا در ارتباط با سرور';
  }

  // ============================================================
  // 📌 تنظیم مرکز و منطقه و دریافت توکن (معادل set_center در MVT)
  // ============================================================
  Future<Map<String, dynamic>> setCenter({
    required int centerId,
    int regionId = -1,
    String? nextUrl,
  }) async {
    try {
      final response = await _dio.post(
        'menus/set-center/',
        data: {
          'center_id': centerId,
          'region_id': regionId,
          if (nextUrl != null) 'next_url': nextUrl,
        },
      );

      if (response.statusCode == 200) {
        final data = ResponseHelper.getData(response.data);

        if (data != null) {
          final redirectUrl = data['next_url'] as String? ?? '';
          String? token;

          final uri = Uri.tryParse(redirectUrl);
          if (uri != null) {
            token = uri.queryParameters['token'];
          }

          return {
            'success': true,
            'center_id': data['center_id'] ?? centerId,
            'region_id': data['region_id'] ?? regionId,
            'token': token,
            'redirect_url': redirectUrl,
            'message': data['message'] ?? 'مرکز با موفقیت تنظیم شد',
          };
        }

        return {
          'success': false,
          'error': 'خطا در تنظیم مرکز',
          'statusCode': response.statusCode,
        };
      }
      return {
        'success': false,
        'error': 'خطا در تنظیم مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic> &&
          errorData.containsKey('errors')) {
        return {
          'success': false,
          'error': errorData,
          'errors': errorData['errors'],
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }
}
