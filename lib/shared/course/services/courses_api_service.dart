// lib/app/services/services/course/courses_api_service.dart
//
// سرویس API برای دوره‌های من (Enrollment List)
// الگو دقیقاً مطابق BlogService + CourseService:
//   - Dio singleton
//   - ResponseHelper برای parsing
//   - خروجی متدها: {'success': bool, 'data': ...} یا {'success': false, 'error': ...}

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/course/models/cart_models.dart';

/// سرویس دریافت لیست دوره‌های ثبت‌نام‌شده کاربر
class CoursesApiService {
  final Dio _dio = Dio();

  /// پارامترهای اسکوپ — اگر مرکز/منطقه نیاز بود اضافه می‌شه (برای ادمین)
  static Map<String, dynamic> _scope({int? centerId, int? regionId}) => {
        if (centerId != null && centerId > 0) 'center_id': centerId,
        if (regionId != null && regionId > 0) 'region_id': regionId,
      };

  /// دریافت دوره‌های ثبت‌نام‌شده کاربر
  /// 
  /// params:
  /// - page: شماره صفحه
  /// - statusFilter: active | completed | null (همه)
  /// - searchQuery: عبارت جستجو (q param)
  Future<Map<String, dynamic>> getUserEnrollments({
    int page = 1,
    String? statusFilter,
    String? searchQuery,
  }) async {
    try {
      final response = await _dio.get(
        '/course/enrollments/',
        queryParameters: {
          'page': page,
          if (statusFilter != null && statusFilter.trim().isNotEmpty)
            'status': statusFilter.trim(),
          if (searchQuery != null && searchQuery.trim().isNotEmpty)
            'q': searchQuery.trim(),
        },
      );

      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': data['results'] ?? [],
          'hasNext': data['next'] != null,
          'currentPage': data['current_page'],
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// دریافت پیشرفت یک دوره خاص (برای show جزئیات)
  Future<Map<String, dynamic>> getProgress(int enrollmentId) async {
    try {
      final response = await _dio.get(
        '/course/enrollments/$enrollmentId/progress/',
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': data['data']};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// دریافت پیشرفت ویدئوهای یک دوره (دقیقه تماشا)
  Future<Map<String, dynamic>> getVideoProgress(int enrollmentId) async {
    try {
      final response = await _dio.get(
        '/course/enrollments/$enrollmentId/video-progress/',
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': data['data'] ?? []};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// بررسی پاسخ OK (success=true در wrapper Django)
  bool _ok(dynamic data) {
    if (data is Map && data['success'] == true) return true;
    // حالت قدیمی: مستقیم data برگشت داده شده
    return data != null;
  }

  /// پردازش خطاهای Dio
  Map<String, dynamic> _fail(DioException e) {
    final message = e.response?.data is Map
        ? (e.response!.data['message'] ?? e.response!.data['error'] ?? 'خطای شبکه')
        : e.message ?? 'خطای شبکه';
    return {'success': false, 'error': message};
  }
}
