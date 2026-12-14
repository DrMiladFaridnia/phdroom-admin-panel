// lib/app/services/services/exam/exam_admin_service.dart
//
// سرویس صفحات ادمین آزمون — هم‌راستا با بک‌اند
// /personality-tests/admin/... (فقط staff).
// الگو دقیقاً مطابق my_tests_service.dart:
//   - ApiClient (singleton) + باز کردن پاکت توسط ResponseInterceptor
//   - خروجی: {'success': bool, 'data': ...} یا {'success': false, 'error': ...}

import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/personality_tests/models/exam/exam_admin_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// برچسب فارسی انواع آزمون — فقط چهار نوع ثابت سامانه.
const List<(String, String)> kExamTypeChoices = [
  ('NEO', 'نئو (NEO)'),
  ('CATTELL', 'کتل (16PF)'),
  ('PMC', 'پی‌ام‌سی'),
  ('EPI', 'شاکله (EPI)'),
];

String examTypeLabel(String code) {
  for (final (value, label) in kExamTypeChoices) {
    if (value == code) return label;
  }
  return code;
}

/// خلاصهٔ نتیجه برای جدول ادمین — «Draft» و پیشوندهای انگلیسی فارسی می‌شوند.
String displayResultSummary(String? summary, {bool interpreted = false}) {
  var text = (summary ?? '').trim();
  const prefixes = [
    'دیتای نمونه — ',
    'دیتای نمونه - ',
    'e2e — ',
    'e2e - ',
  ];
  for (final prefix in prefixes) {
    if (text.startsWith(prefix)) {
      text = text.substring(prefix.length).trim();
      break;
    }
  }
  // اگر وضعیت تفسیرشده است، برچسب پیش‌نویس گمراه‌کننده نشان داده نشود.
  if (interpreted &&
      (text.isEmpty ||
          text.toLowerCase() == 'draft' ||
          text == 'در حال انجام')) {
    return 'تکمیل‌شده';
  }
  if (text.isEmpty || text.toLowerCase() == 'draft') {
    return interpreted ? 'تکمیل‌شده' : 'در حال انجام';
  }
  return text;
}

class ExamAdminService {
  final ApiClient _apiClient = ApiClient();

  static const String _base = '/personality-tests';

  /// پارامترهای اسکوپ مرکز/منطقه — بک‌اند (CenterContextMixin + trusted_scope)
  /// دامنه را از همین‌ها و نقش کارمند می‌خواند؛ هر مرکز نسخهٔ خودش از همان
  /// چهار آزمون را با قیمت خودش دارد.
  static Map<String, dynamic> _scope({int? centerId, int? regionId}) => {
        if (centerId != null && centerId > 0) 'center_id': centerId,
        if (regionId != null && regionId > 0) 'region_id': regionId,
      };

  // ============================================================
  // آزمون‌ها
  // ============================================================

  /// فهرست ادمین آزمون‌ها (فعال+غیرفعال) — GET admin/exams/
  Future<Map<String, dynamic>> getExams({
    int? page,
    String? search,
    String status = 'all', // all | active | inactive
    String? examType,
    int pageSize = 20,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/admin/exams/',
        queryParameters: {
          if (page != null && page > 1) 'page': page,
          'page_size': pageSize,
          if (status != 'all') 'status': status,
          if (examType != null && examType.isNotEmpty) 'exam_type': examType,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          ..._scope(centerId: centerId, regionId: regionId),
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated<ExamAdminModel>.fromData(
            data,
            ExamAdminModel.fromJson,
          ),
        };
      }
      return {'success': false, 'error': _message(data, 'خطا در دریافت آزمون‌ها')};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای ناشناخته در دریافت آزمون‌ها'};
    }
  }

  /// ویرایش آزمون (قیمت/رایگان/فعال/نام/.../تصویر) — PATCH admin/exams/{id}/
  /// فقط کلیدهای غیرnull در payload می‌روند (partial سمت سرور).
  /// اگر تصویر جدید باشد، با FormData ارسال می‌شود.
  Future<Map<String, dynamic>> updateExam(
    int examId,
    Map<String, dynamic> payload, {
    String? imagePath,
    Uint8List? imageBytes,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final hasImage = imageBytes != null && imageBytes.isNotEmpty;
      // وب و دسکتاپ هر دو از بایت‌های انتخاب‌شده می‌فرستند تا مسیر فایل
      // محلی (که در وب وجود ندارد) مانع آپلود نشود.
      final requestData = hasImage
          ? FormData.fromMap({
              ...payload.map((k, v) => MapEntry(k, v)),
              'image': MultipartFile.fromBytes(
                imageBytes,
                filename: (imagePath != null && imagePath.trim().isNotEmpty)
                    ? imagePath
                    : 'exam.jpg',
              ),
            })
          : payload;
      // دامنه به‌صورت query_params می‌رود: CenterContextMixin پیش از هر چیز
      // آن‌ها را از query_params می‌خواند، پس برای PATCH هم همین مسیر معتبر است.
      final response = await _apiClient.dio.patch(
        '$_base/admin/exams/$examId/',
        data: requestData,
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final responseData = response.data;
      if (_ok(responseData) && responseData is Map<String, dynamic>) {
        return {'success': true, 'data': ExamAdminModel.fromJson(responseData)};
      }
      return {'success': false, 'error': _message(responseData, 'خطا در ویرایش آزمون')};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای ناشناخته در ویرایش آزمون'};
    }
  }

  // ============================================================
  // نتایج (آزمون‌دهندگان)
  // ============================================================

  /// فهرست نتایج همهٔ کاربران — GET admin/results/ با فیلتر آزمون/جستجو.
  Future<Map<String, dynamic>> getResults({
    int? page,
    int? examId,
    String? search,
    String? interpreted, // 'true' | 'false' | null
    String? examType,
    int pageSize = 20,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/admin/results/',
        queryParameters: {
          if (page != null && page > 1) 'page': page,
          'page_size': pageSize,
          if (examId != null) 'exam': examId,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (interpreted != null) 'is_interpreted': interpreted,
          if (examType != null && examType.isNotEmpty) 'exam_type': examType,
          ..._scope(centerId: centerId, regionId: regionId),
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated<ExamResultRow>.fromData(
            data,
            ExamResultRow.fromJson,
          ),
        };
      }
      return {'success': false, 'error': _message(data, 'خطا در دریافت نتایج')};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای ناشناخته در دریافت نتایج'};
    }
  }

  /// جزئیات کامل یک نتیجه (پاسخ‌ها/نمرات/تفسیر) — GET admin/results/{id}/
  Future<Map<String, dynamic>> getResultDetail(
    int resultId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/admin/results/$resultId/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map<String, dynamic>) {
        return {'success': true, 'data': ExamResultDetail.fromJson(data)};
      }
      return {'success': false, 'error': _message(data, 'خطا در دریافت جزئیات نتیجه')};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای ناشناخته در دریافت جزئیات نتیجه'};
    }
  }

  // ── helpers ──────────────────────────────────────────────

  /// پاکت {success,data} توسط ResponseInterceptor باز شده؛ پس هر مپ
  /// موفق است مگر خودش success=false داشته باشد (پاسخ‌های unwrapped
  /// مثل جزئیات نتیجه هیچ‌گاه کلید success/results ندارند).
  bool _ok(dynamic data) {
    if (data == null) return true;
    if (data is Map) {
      if (data.containsKey('success')) return data['success'] == true;
      return true;
    }
    return false;
  }

  String _message(dynamic data, String fallback) {
    return fallback;
  }

  Map<String, dynamic> _fail(DioException e) {
    final apiError = e.apiError;
    return {
      'success': false,
      'error': apiError?.getFirstErrorMessage() ?? 'خطا در ارتباط با سرور',
    };
  }
}
