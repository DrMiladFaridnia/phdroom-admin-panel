// lib/app/services/services/course/certificate_service.dart
//
// سرویس سیستم گواهینامه (Template/Field/Element/Certificate) — LMS
// هم‌راستا با بک‌اند Django (/course/certificate-templates/, /course/certificates/)
//
// الگو دقیقاً مطابق CourseService/BlogService:
//   - ApiClient (singleton) + ResponseHelper
//   - خروجی متدها: {'success': bool, 'data': ...} یا {'success': false, 'error': ...}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';

class CertificateService {
  final ApiClient _apiClient = ApiClient();

  static const String _base = '/course';

  // ============================================================
  // 🖼 قالب‌های گواهینامه
  // ============================================================

  /// لیست قالب‌ها — صفحه‌بندی‌شده با فیلتر
  Future<Map<String, dynamic>> getTemplates({
    String? search,
    String? status,
    String? orientation,
    int? centerId,
    int? regionId,
    bool? isDefault,
    int? page,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificate-templates/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          if (orientation != null && orientation.isNotEmpty)
            'orientation': orientation,
          if (centerId != null) 'center_id': centerId,
          if (regionId != null) 'region_id': regionId,
          if (isDefault != null) 'is_default': isDefault ? 'true' : 'false',
          if (page != null && page > 1) 'page': page,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, CertificateTemplateModel.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// جزئیات قالب — شامل fields و elements
  Future<Map<String, dynamic>> getTemplateDetail(int id) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificate-templates/$id/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        return {
          'success': true,
          'data': {
            'template': CertificateTemplateModel.fromJson(map),
            'fields': map['fields'] is List
                ? (map['fields'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(CertificateFieldModel.fromJson)
                    .toList()
                : <CertificateFieldModel>[],
            'elements': map['elements'] is List
                ? (map['elements'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(CertificateElementModel.fromJson)
                    .toList()
                : <CertificateElementModel>[],
          },
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ایجاد قالب — multipart به دلیل background
  Future<Map<String, dynamic>> createTemplate({
    required String title,
    required String orientation, // portrait/landscape
    required int width,
    required int height,
    String description = '',
    bool isActive = false,
    XFile? background,
  }) async {
    try {
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('description', description);
      field('orientation', orientation);
      field('width', width);
      field('height', height);
      field('status', isActive ? 'active' : 'draft');

      final bg = await _anyMultipart(background);
      if (bg != null) {
        formData.files.add(MapEntry('background', bg));
      }

      final response = await _apiClient.dio.post(
        '$_base/certificate-templates/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CertificateTemplateModel.fromJson(
              Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش قالب — partial (title/description/status/is_default/background/ابعاد)
  /// [removeBackground] → ارسال مقدار خالی؛ DRF فیلد ImageField را پاک می‌کند
  Future<Map<String, dynamic>> updateTemplate({
    required int id,
    String? title,
    String? description,
    String? status,
    bool? isDefault,
    String? orientation,
    int? width,
    int? height,
    XFile? background,
    bool removeBackground = false,
  }) async {
    try {
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('description', description);
      field('status', status);
      field('is_default', isDefault);
      field('orientation', orientation);
      field('width', width);
      field('height', height);

      final bg = await _anyMultipart(background);
      if (bg != null) {
        formData.files.add(MapEntry('background', bg));
      } else if (removeBackground) {
        formData.fields.add(const MapEntry('background', ''));
      }

      final response = await _apiClient.dio.patch(
        '$_base/certificate-templates/$id/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CertificateTemplateModel.fromJson(
              Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteTemplate(int id) async {    try {
      final response = await _apiClient.dio.delete(
        '$_base/certificate-templates/$id/',
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': null};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// فعال/غیرفعال کردن قالب + تعیین پیش‌فرض
  Future<Map<String, dynamic>> setTemplateStatus({
    required int id,
    required String status, // active / archived / draft
    bool? isDefault,
  }) =>
      updateTemplate(id: id, status: status, isDefault: isDefault);

  // ============================================================
  // 🏷 Dynamic Fields قالب (برای Designer)
  // ============================================================

  /// فیلدهای قابل استفاده در یک قالب (list — از getTemplateDetail هم می‌آید)
  Future<Map<String, dynamic>> getTemplateFields(int templateId) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificate-templates/$templateId/fields/',
      );
      final data = response.data;
      if (_ok(data)) {
        final fields = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(CertificateFieldModel.fromJson)
                .toList()
            : <CertificateFieldModel>[];
        return {'success': true, 'data': fields};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🧩 عناصر قالب + Bulk Save Layout
  // ============================================================

  /// Bulk Save کل Layout — PUT certificate-templates/{id}/layout/
  /// elements: ({id?}, element_type, name, field_key?, text?, image_data?,
  ///           x, y, width, height, rotation, z_index, is_required,
  ///           visible, locked, style)
  /// [version] → Conflict Handling (409 در صورت تغییر همزمان)
  /// خروجی موفق: data = {created:[...], updated:[...], deleted_count, version}
  Future<Map<String, dynamic>> saveLayout(
    int templateId,
    List<CertificateElementModel> elements, {
    int? version,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '$_base/certificate-templates/$templateId/layout/',
        data: {
          'elements': elements.map((e) => e.toJson()).toList(),
          if (version != null) 'version': version,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        final map = data is Map ? Map<String, dynamic>.from(data) : null;
        return {'success': true, 'data': map};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// داده پیش‌نمایش قالب — با Enrollment واقعی (اختیاری) بدون هیچ نوشتن در DB
  Future<Map<String, dynamic>> previewTemplate(
    int templateId, {
    int? enrollmentId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificate-templates/$templateId/preview/',
        queryParameters: {
          if (enrollmentId != null) 'enrollment_id': enrollmentId,
        },
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': Map<String, dynamic>.from(data),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// Preview PDF واقعی — با همان Renderer صدور؛ خروجی بایت PDF
  Future<Map<String, dynamic>> previewTemplatePdf(
    int templateId, {
    int? enrollmentId,
    Map<String, String>? values,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/certificate-templates/$templateId/preview-pdf/',
        data: {
          if (enrollmentId != null) 'enrollment_id': enrollmentId,
          if (values != null && values.isNotEmpty) 'values': values,
        },
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در تولید پیش‌نمایش PDF'};
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// آپلود/تغییر/حذف تصویر Background قالب (بدون تغییر سایر فیلدها)
  Future<Map<String, dynamic>> updateTemplateBackground({
    required int id,
    XFile? background,
    bool remove = false,
  }) =>
      updateTemplate(id: id, background: background, removeBackground: remove);

  // ============================================================
  // 🧾 گواهینامه‌های صادرشده
  // ============================================================

  /// لیست گواهینامه‌ها — صفحه‌بندی‌شده
  Future<Map<String, dynamic>> getCertificates({
    String? search,
    String? status,
    int? courseId,
    int? userId,
    int? page,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificates/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          if (courseId != null) 'course_id': courseId,
          if (userId != null) 'user_id': userId,
          if (page != null && page > 1) 'page': page,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, CertificateModel.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// جزئیات گواهینامه
  Future<Map<String, dynamic>> getCertificate(int id) async {
    try {
      final response = await _apiClient.dio.get('$_base/certificates/$id/');
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CertificateModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// دانلود فایل گواهینامه — endpoint محافظت‌شده (AuthInterceptor token می‌فرستد)
  /// خروجی: bytes فایل PDF
  Future<Map<String, dynamic>> downloadCertificate(int id) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificates/$id/download/',
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در دانلود فایل'};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ابطال گواهینامه — فقط Staff
  Future<Map<String, dynamic>> revokeCertificate(
    int id, {
    required String reason,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/certificates/$id/revoke/',
        data: {'revocation_reason': reason},
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': null};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// اعتبارسنجی عمومی با کد — GET course/certificates/verify/{code}/ (بدون Auth)
  Future<Map<String, dynamic>> verifyCertificate(String code) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/certificates/verify/$code/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {'success': true, 'data': Map<String, dynamic>.from(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// صدور گواهینامه برای ثبت‌نام تکمیل‌شده کاربر —
  /// POST enrollments/{id}/certificate/ (ایدمپوتنت سرور؛ خروجی Certificate)
  Future<Map<String, dynamic>> issueForEnrollment(int enrollmentId) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/enrollments/$enrollmentId/certificate/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'message': ResponseHelper.getMessage(data),
          'data': CertificateModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {
        'success': false,
        'error': ResponseHelper.getMessage(data),
        if (data is Map && data['errors'] != null)
          'errors': ResponseHelper.getErrors(data),
      };
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// افزودن فیلد پویا به قالب (field_key باید منحصر به فرد باشد)
  /// [source] باید از Whitelist بک‌اند باشد؛ برای فیلد سفارشی `custom` + [defaultValue]
  Future<Map<String, dynamic>> createTemplateField({
    required int templateId,
    required String fieldKey,
    required String label,
    required String source,
    String dataType = 'text',
    bool isRequired = false,
    String? placeholder,
    String defaultValue = '',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/certificate-templates/$templateId/fields/',
        data: {
          'field_key': fieldKey,
          'label': label,
          'source': source,
          'data_type': dataType,
          'is_required': isRequired,
          if (placeholder != null) 'placeholder': placeholder,
          if (defaultValue.isNotEmpty) 'default_value': defaultValue,
        },
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CertificateFieldModel.fromJson(
              Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// فیلدهای پیش‌فرض استاندارد — بعد از ایجاد قالب سید می‌شوند
  /// تا Designer بدون Hardcode کار کند
  Future<void> seedDefaultFields(int templateId) async {
    const defaults = <Map<String, String>>[
      {
        'key': 'user_name',
        'label': 'نام دریافت‌کننده',
        'source': 'user_name',
        'type': 'text'
      },
      {
        'key': 'course_title',
        'label': 'عنوان دوره',
        'source': 'course_title',
        'type': 'text'
      },
      {
        'key': 'certificate_number',
        'label': 'شماره گواهینامه',
        'source': 'certificate_number',
        'type': 'text'
      },
      {
        'key': 'verification_code',
        'label': 'کد اعتبارسنجی',
        'source': 'verification_code',
        'type': 'text'
      },
      {
        'key': 'issue_date',
        'label': 'تاریخ صدور',
        'source': 'issue_date',
        'type': 'date'
      },
      {
        'key': 'completion_date',
        'label': 'تاریخ تکمیل دوره',
        'source': 'completion_date',
        'type': 'date'
      },
    ];
    for (final f in defaults) {
      await createTemplateField(
        templateId: templateId,
        fieldKey: f['key']!,
        label: f['label']!,
        source: f['source']!,
        dataType: f['type']!,
      );
    }
  }

  // ============================================================
  // 🔧 helpers
  // ============================================================

  /// دانلود بایت یک Asset عمومی (media سرور) — برای انتقال تصویر بین قالب‌ها
  Future<Uint8List?> fetchAssetBytes(String url) async {
    try {
      final response = await Dio().get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (response.statusCode == 200 && data != null) {
        return Uint8List.fromList(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  bool _ok(dynamic data) {
    if (data == null) return true;
    if (data is Map<String, dynamic>) {
      if (data.isEmpty) return true;
      if (data.length == 1 && data.containsKey('message')) return true;
      if (data.containsKey('success')) return data['success'] == true;
    }
    return ResponseHelper.isSuccess(data);
  }

  Map<String, dynamic> _fail(DioException e) {
    final apiError = e.apiError;
    return {
      'success': false,
      'error': CommerceErrorHandler.formErrorText(
        apiError?.message,
        apiError?.errors,
        fallback: 'خطا در ارتباط با سرور',
      ),
      if (apiError?.errors != null && apiError!.errors!.isNotEmpty)
        'errors': apiError.errors,
      'statusCode': apiError?.statusCode ?? e.response?.statusCode,
    };
  }

  Future<MultipartFile?> _anyMultipart(XFile? file) async {
    if (file == null) return null;
    // ابتدا bytes — سازگار با XFile.fromData (حافظه)؛ fallback: path
    try {
      final bytes = await file.readAsBytes();
      return MultipartFile.fromBytes(bytes, filename: file.name);
    } catch (_) {
      if (kIsWeb) return null;
      return MultipartFile.fromFile(file.path, filename: file.name);
    }
  }
}