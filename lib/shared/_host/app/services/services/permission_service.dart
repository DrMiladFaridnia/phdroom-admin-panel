// lib/app/services/services/permission_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';

class PermissionService {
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
  // 📌 دریافت دسترسی به یک منو
  // ============================================================
  Future<bool> hasMenuPermission({
    required int menuId,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) async {
    print('🌐 [PermissionService] Request: menuId=$menuId, action=$action');

    try {
      final response = await _dio.get(
        'access/accesses/has-permission/',
        queryParameters: {
          'menu_id': menuId,
          'action': action,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      print('📦 [PermissionService] response.data = ${response.data}');

      final data = ResponseHelper.getData(response.data);
      print('📦 [PermissionService] After getData: $data');

      if (data != null) {
        final result = data['has_permission'] ?? false;
        print('✅ [PermissionService] Result: $result');
        return result;
      }
      print('⚠️ [PermissionService] Data is null');
      return false;
    } on DioException catch (e) {
      print('❌ [PermissionService] DioException: ${e.message}');
      return false;
    } catch (e) {
      print('❌ [PermissionService] Error: $e');
      return false;
    }
  }

  // ============================================================
  // 📌 دریافت دسترسی‌های چند منو به صورت همزمان
  // ============================================================
  Future<Map<int, bool>> hasPermissions({
    required List<int> menuIds,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) async {
    final results = <int, bool>{};

    try {
      final futures = menuIds.map((menuId) async {
        final result = await hasMenuPermission(
          menuId: menuId,
          action: action,
          centerId: centerId,
          regionId: regionId,
        );
        return MapEntry(menuId, result);
      });

      final entries = await Future.wait(futures);
      for (final entry in entries) {
        results[entry.key] = entry.value;
      }
    } catch (e) {
      print('⚠️ خطا در دریافت دسترسی‌ها: $e');
    }

    return results;
  }

  // ============================================================
  // 📌 دریافت لیست دسترسی‌های یک نقش (برای Bulk)
  // ============================================================
  Future<Map<String, dynamic>> getRoleMenuAccess({
    required int roleId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'access/accesses/bulk/',
        queryParameters: {
          'role': roleId,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      final data = ResponseHelper.getData(response.data);

      if (data != null) {
        // تبدیل all_items -> items برای سازگاری با MVT
        if (data['all_items'] != null && data['items'] == null) {
          data['items'] = data['all_items'];
        }
        if (data['MENU_ID'] != null) {
          data['menu_id'] = data['MENU_ID'];
        }

        return {
          'success': true,
          'data': data,
          'message':
              response.data?['message'] ?? 'دسترسی‌ها با موفقیت دریافت شد',
        };
      }

      return {
        'success': false,
        'error': 'خطا در دریافت دسترسی‌ها',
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

  // ============================================================
  // 📌 ذخیره دسترسی‌های یک نقش (Bulk)
  // ============================================================
  Future<Map<String, dynamic>> saveRoleMenuAccess({
    required int roleId,
    required Map<String, dynamic> payload,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final formData = <String, dynamic>{};
      formData['role'] = roleId;

      payload.forEach((key, value) {
        if (value is bool) {
          formData[key] = value ? 'on' : 'off';
        } else {
          formData[key] = value;
        }
      });

      final response = await _dio.post(
        'access/accesses/bulk/',
        data: formData,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
        options: Options(
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message':
              response.data?['message'] ??
              response.data?['detail'] ??
              'دسترسی‌ها با موفقیت ذخیره شد.',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ذخیره دسترسی‌ها',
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

  // ============================================================
  // 📌 دریافت لیست نقش‌ها
  // ============================================================
  Future<Map<String, dynamic>> getRoles({
    required int centerId,
    required int regionId,
    int page = 1,
    String query = '',
  }) async {
    try {
      final response = await _dio.get(
        'access/roles/',
        queryParameters: {
          'page': page,
          if (query.isNotEmpty) 'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      final data = ResponseHelper.getData(response.data);

      if (data != null) {
        return {
          'success': true,
          'results': data['results'] ?? [],
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 1,
          'currentPage': data['current_page'] ?? 1,
          'message': response.data?['message'] ?? 'نقش‌ها با موفقیت دریافت شد',
        };
      }

      return {
        'success': false,
        'error': 'خطا در دریافت نقش‌ها',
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
