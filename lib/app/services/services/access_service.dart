// lib/app/services/services/access_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';

class AccessService {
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
        // اگر data داخل success_response بود
        if (data.containsKey('data') && data['data'] is Map) {
          final innerData = data['data'] as Map;
          if (innerData.containsKey('errors')) {
            return innerData;
          }
          if (innerData.containsKey('detail')) {
            return innerData['detail'];
          }
          if (innerData.containsKey('message')) {
            return innerData['message'];
          }
          if (innerData.containsKey('error')) {
            return innerData['error'];
          }
          return innerData;
        }
        return data;
      }
      return data;
    }
    return e.message ?? 'خطا در ارتباط با سرور';
  }

  // ============================================================
  // 📌 دریافت داده‌های دسترسی برای یک نقش خاص
  // ============================================================
  Future<Map<String, dynamic>> getRoleMenuAccess({
    required int roleId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        '/access/accesses/bulk/',
        queryParameters: {
          'role': roleId,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;

        // 🔥 تطابق با MVT: all_items -> items
        if (data['all_items'] != null && data['items'] == null) {
          data['items'] = data['all_items'];
        }

        if (data['MENU_ID'] != null) {
          data['menu_id'] = data['MENU_ID'];
        }

        return {
          'success': true,
          'data': data,
          'message': data['message'] ?? 'دسترسی‌ها با موفقیت دریافت شد',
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
  // 📌 دریافت دسترسی‌های یک نقش با roleId (بدون نیاز به سلکت باکس)
  // ============================================================
  Future<Map<String, dynamic>> getRoleAccessDetail({
    required int roleId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        '/access/roles/$roleId/edit/access/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final data = response.data;

        // 🔥 تطابق با MVT: all_items -> items
        if (data['all_items'] != null && data['items'] == null) {
          data['items'] = data['all_items'];
        }

        if (data['MENU_ID'] != null) {
          data['menu_id'] = data['MENU_ID'];
        }

        return {
          'success': true,
          'data': data,
          'message': data['message'] ?? 'دسترسی‌ها با موفقیت دریافت شد',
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
        '/access/roles/',
        queryParameters: {
          'page': page,
          if (query.isNotEmpty) 'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final results = (data['results'] as List)
            .map((json) => RoleModel.fromJson(json))
            .toList();
        return {
          'success': true,
          'results': results,
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 1,
          'currentPage': data['current_page'] ?? 1,
          'message': data['message'] ?? 'نقش‌ها با موفقیت دریافت شد',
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

  // ============================================================
  // 📌 ذخیره دسترسی‌های نقش (فرم توده‌ای)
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
        '/access/accesses/bulk/',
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
              response.data?['detail'] ??
              response.data?['message'] ??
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
  // 📌 ذخیره دسترسی‌های نقش با roleId (بدون نیاز به سلکت باکس)
  // ============================================================
  Future<Map<String, dynamic>> saveRoleAccessDetail({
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
        '/access/roles/$roleId/edit/access/',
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
              response.data?['detail'] ??
              response.data?['message'] ??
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

  Future<Map<String, dynamic>> saveRoleActionsBulk({
    required int roleId,
    required List<Map<String, dynamic>> actions,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.post(
        '/access/role-actions/bulk/',
        data: {
          'role': roleId,
          'actions': actions,
          'center_id': centerId,
          'region_id': regionId,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message':
              response.data?['message'] ?? 'اکشن‌ها با موفقیت ذخیره شد.',
        };
      }
      return {'success': false, 'error': 'خطا در ذخیره اکشن‌ها'};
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
}
