// lib/app/services/services/customer_center_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';

/// سرویس انتخاب مرکز/مجموعه‌ی متقاضی (مخصوص مشتری)
class CustomerCenterService {
  final Dio _dio = ApiClient().dio;

  // ============================================================
  // 📌 دریافت گزینه‌های مرکز (فقط مراکز + مجموعه جانا گستر)
  // ============================================================
  Future<Map<String, dynamic>> getCenterOptions() async {
    try {
      final response = await _dio.get('customers/center-options/');

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final raw = ResponseHelper.getRawData(data);
        final List<SelectionOption> options = [];

        if (raw is Map<String, dynamic>) {
          final rawOptions = raw['options'];
          if (rawOptions is List) {
            for (final item in rawOptions) {
              if (item is Map<String, dynamic>) {
                options.add(SelectionOption.fromJson(item));
              }
            }
          }
        }

        return {'success': true, 'options': options};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در دریافت لیست مراکز',
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 ذخیره‌ی مرکز/مجموعه‌ی انتخاب‌شده‌ی متقاضی
  // ============================================================
  Future<Map<String, dynamic>> setCenter({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.post(
        'customers/set-center/',
        data: {
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'center_id': centerId,
          'region_id': regionId,
          'message': ResponseHelper.getMessage(data),
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ذخیره‌ی مرکز',
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }
}
