// lib/app/services/services/role_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';

class RoleService {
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
  // 📌 کانال دامنه: نشست ← center_id/region_id | مقصد ← for_*
  // ============================================================

  /// `centerId`/`regionId` دامنهٔ **نشست** است (لایهٔ دسترسی Django همان را
  /// می‌سنجد) و `forCenterId`/`forRegionId` دامنهٔ **مقصد** را اعلام می‌کنند —
  /// دیالوگ مرکز/موسسه نمی‌تواند مقصد را در کانال نشست بفرستد، وگرنه
  /// مدیر کل/منطقهٔ غیرسوپریوزر ۴۰۳ می‌گیرد.
  static Map<String, dynamic> _scope(
    int centerId,
    int regionId, {
    int? forCenterId,
    int? forRegionId,
  }) {
    final params = <String, dynamic>{
      'center_id': centerId,
      'region_id': regionId,
    };
    if (forCenterId != null) params['for_center_id'] = forCenterId;
    if (forRegionId != null) params['for_region_id'] = forRegionId;
    return params;
  }

  // ============================================================
  // 📌 دریافت لیست نقش‌ها (با جستجو و صفحه‌بندی)
  // ============================================================
  Future<Map<String, dynamic>> getRoles({
    int page = 1,
    String query = '',
    int centerId = -1,
    int regionId = -1,
    int? forCenterId,
    int? forRegionId,
    CancelToken? cancelToken,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _dio.get(
        '/access/roles/',
        queryParameters: {
          'page': page,
          if (query.isNotEmpty) 'q': query,
          ..._scope(centerId, regionId,
              forCenterId: forCenterId, forRegionId: forRegionId),
        },
        cancelToken: cancelToken,
        options: receiveTimeout == null
            ? null
            : Options(receiveTimeout: receiveTimeout),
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
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت نقش‌ها',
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

  // ============================================================
  // 📌 دریافت یک نقش (برای ویرایش)
  // ============================================================
  Future<RoleModel?> getRole(
    int id, {
    int centerId = -1,
    int regionId = -1,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final response = await _dio.get(
        '/access/roles/$id/',
        queryParameters: _scope(centerId, regionId,
            forCenterId: forCenterId, forRegionId: forRegionId),
      );

      if (response.statusCode == 200) {
        return RoleModel.fromJson(response.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 📌 ایجاد نقش جدید
  // ============================================================
  Future<Map<String, dynamic>> createRole(
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final response = await _dio.post(
        '/access/roles/create/',
        data: data,
        queryParameters: _scope(centerId, regionId,
            forCenterId: forCenterId, forRegionId: forRegionId),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'role': RoleModel.fromJson(response.data['role']),
          'message': response.data['detail'] ?? 'نقش با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد نقش',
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

  // ============================================================
  // 📌 ویرایش نقش
  // ============================================================
  Future<Map<String, dynamic>> updateRole(
    int id,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final response = await _dio.put(
        '/access/roles/$id/',
        data: data,
        queryParameters: _scope(centerId, regionId,
            forCenterId: forCenterId, forRegionId: forRegionId),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'role': RoleModel.fromJson(response.data['role']),
          'message': response.data['detail'] ?? 'نقش با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش نقش',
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

  // ============================================================
  // 📌 حذف نقش (با پردازش کامل خطاها)
  // ============================================================
  Future<Map<String, dynamic>> deleteRole(
    int id, {
    int centerId = -1,
    int regionId = -1,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final response = await _dio.delete(
        '/access/roles/$id/delete/',
        queryParameters: _scope(centerId, regionId,
            forCenterId: forCenterId, forRegionId: forRegionId),
      );

      // هر کد وضعیت 2xx را موفق در نظر بگیر
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return {
          'success': true,
          // بک‌اند پیام یکدست را در `message` می‌فرستد (و اگر نقشی مرحله‌ای
          // را بی‌مسئول کرده باشد، همان‌جا گزارش می‌کند).
          'message': response.data?['message'] ??
              response.data?['detail'] ??
              'نقش با موفقیت حذف شد',
          'releasedSteps': response.data?['data']?['released_steps'] ?? 0,
        };
      }

      return {
        'success': false,
        'error': 'خطا در حذف نقش (کد وضعیت: ${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      // اگر DioException با پاسخ 204 یا هر کد 2xx برگردد، آن را موفق در نظر بگیر
      if (e.response?.statusCode != null &&
          e.response!.statusCode! >= 200 &&
          e.response!.statusCode! < 300) {
        return {
          'success': true,
          'message': e.response?.data?['message'] ??
              e.response?.data?['detail'] ??
              'نقش با موفقیت حذف شد',
          'releasedSteps': e.response?.data?['data']?['released_steps'] ?? 0,
        };
      }

      // ✅ پردازش کامل خطا - مثل cloud_service
      final errorData = _extractErrorData(e);

      // اگر errorData یک Map بود و شامل errors بود، اونو کامل برگردون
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
  // 📌 دریافت نقش‌های یک کاربر خاص (برای ویرایش کاربر)
  // ============================================================
  Future<List<RoleModel>> getUserRoles(int userId) async {
    try {
      final response = await _dio.get('/accounts/user-roles/');
      if (response.statusCode == 200) {
        final data = response.data['results'] as List;
        return data.map((json) => RoleModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ============================================================
  // 📌 انتساب نقش+مرکز (GW1-01 · AccessAction role.assign)
  // ============================================================
  Future<Map<String, dynamic>> assignUserRoleCenter({
    required int userId,
    required int roleId,
    required int centerId,
    required int regionId,
    int? seatCenterId,
    int? seatRegionId,
  }) async {
    try {
      final response = await _dio.post(
        '/access/user-role-centers/',
        data: {
          'user_id': userId,
          'role_id': roleId,
          if (seatCenterId != null) 'center_id': seatCenterId,
          if (seatRegionId != null) 'region_id': seatRegionId,
        },
        queryParameters: _scope(centerId, regionId),
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'نقش با موفقیت انتساب شد',
          'data': response.data?['data'],
        };
      }
      return {
        'success': false,
        'error': _extractErrorData(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
          ),
        ),
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: $e'};
    }
  }

  Future<Map<String, dynamic>> listUserRoleCenters({
    required int centerId,
    required int regionId,
    int? userId,
    int? roleId,
    int page = 1,
  }) async {
    try {
      final response = await _dio.get(
        '/access/user-role-centers/',
        queryParameters: {
          ..._scope(centerId, regionId),
          'page': page,
          if (userId != null) 'user_id': userId,
          if (roleId != null) 'role_id': roleId,
        },
      );
      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'results': data['results'] ?? data['data']?['results'] ?? [],
          'count': data['count'] ?? data['data']?['count'] ?? 0,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت انتساب‌ها'};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    }
  }

  Future<Map<String, dynamic>> deleteUserRoleCenter({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.delete(
        '/access/user-role-centers/$id/',
        queryParameters: _scope(centerId, regionId),
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'انتساب حذف شد',
        };
      }
      return {'success': false, 'error': 'خطا در حذف انتساب'};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    }
  }
}
