// lib/app/services/services/course/course_service.dart
//
// سرویس ماژول دوره‌ها (LMS) — هم‌راستا با بک‌اند Django (/course/...)
// الگو دقیقاً مطابق BlogService:
//   - ApiClient (singleton) + ResponseHelper
//   - خروجی متدها: {'success': bool, 'data': ...} یا {'success': false, 'error': ...}
//   - ResponseInterceptor پاکت استاندارد را باز می‌کند؛ response.data = data

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart' show lookupMimeType;

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// با هر ثبت یا ویرایش دوره، فهرست مدیریت دوره‌ها از صفحهٔ اول دوباره خوانده می‌شود.
final ValueNotifier<int> courseManagementListRevision = ValueNotifier<int>(0);

void notifyCourseManagementListChanged() {
  courseManagementListRevision.value++;
}

/// کلید هدر سبد مهمان — فقط از هدر (هرگز query/URL)
const String kCartSessionHeader = 'X-Session-Key';

class CourseService {
  final ApiClient _apiClient = ApiClient();

  static const String _base = '/course';

  /// پارامترهای اسکوپ مرکز/منطقه — بک‌اند CenterContextMixin این‌ها را از
  /// query_params می‌خواند؛ مدیر غیراستف بدون آن‌ها لیست خالی/404 می‌گیرد.
  static Map<String, dynamic> _scope({int? centerId, int? regionId}) => {
        if (centerId != null && centerId > 0) 'center_id': centerId,
        if (regionId != null && regionId > 0) 'region_id': regionId,
      };

  // ============================================================
  // 📚 دوره‌ها
  // ============================================================

  /// لیست دوره‌ها — عمومی: فقط منتشرشده‌ها؛ ادمین: با status
  Future<Map<String, dynamic>> getCourses({
    String? q,
    String? type, // course_type.type (online/offline/...)
    int? courseType,
    int? category,
    bool deep = false,
    String? level,
    String? status,
    bool? isFree,
    bool? isActive,
    int? tag,
    num? minPrice,
    num? maxPrice,
    String? ordering,
    int? page,
    int? centerId,
    int? regionId,
    CancelToken? cancelToken,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/',
        queryParameters: {
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
          if (courseType != null) 'course_type': courseType,
          if (category != null) 'category': category,
          if (deep) 'deep': '1',
          if (level != null && level.isNotEmpty) 'level': level,
          if (status != null && status.isNotEmpty) 'status': status,
          if (isFree != null) 'is_free': isFree ? 'true' : 'false',
          if (isActive != null) 'is_active': isActive ? 'true' : 'false',
          if (tag != null) 'tag': tag,
          if (minPrice != null) 'min_price': minPrice,
          if (maxPrice != null) 'max_price': maxPrice,
          if (ordering != null && ordering.isNotEmpty) 'ordering': ordering,
          if (page != null && page > 1) 'page': page,
          ..._scope(centerId: centerId, regionId: regionId),
        },
        cancelToken: cancelToken,
        options: receiveTimeout == null
            ? null
            : Options(receiveTimeout: receiveTimeout),
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, Course.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// شمارش دوره‌ها به تفکیک وضعیت — GET courses/status-counts/
  /// خروجی data: {total, draft, published, suspended, archived}
  Future<Map<String, dynamic>> getStatusCounts({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/status-counts/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        int num(String key) =>
            int.tryParse((data[key] ?? 0).toString()) ?? 0;
        return {
          'success': true,
          'data': {
            'total': num('total'),
            'draft': num('draft'),
            'published': num('published'),
            'suspended': num('suspended'),
            'archived': num('archived'),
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

  /// همه دوره‌ها (برای dropdown ادمین — صفحات را تا انتها می‌خواند)
  Future<Map<String, dynamic>> getAllCourses({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final all = <Course>[];
      var page = 1;
      while (true) {
        final result = await getCourses(
          page: page,
          centerId: centerId,
          regionId: regionId,
        );
        if (result['success'] != true) return result;
        final pg = result['data'] as CoursePaginated<Course>;
        all.addAll(pg.results);
        if (!pg.hasNext || page >= 50) break;
        page++;
      }
      return {'success': true, 'data': all};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': Course.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ایجاد دوره — multipart به دلیل cover_image/intro_video
  Future<Map<String, dynamic>> createCourse({
    required String title,
    required String description,
    String? summary,
    String? slug,
    required int courseType,
    int? category,
    String level = 'beginner',
    int duration = 0,
    int? capacity,
    String? meetingLink,
    String? address,
    required bool isFree,
    required String price, // رشته رقم
    required String status, // draft یا ... (انتشار از اکشن publish)
    bool unlockSequentially = false,
    bool isActive = true,
    String? startAtIso,
    String? endAtIso,
    String? publishAtIso,
    List<int> tagIds = const [],
    XFile? coverImage,
    XFile? introVideo,
    XFile? introVideoThumbnail,
    int? introVideoDuration,
    int? centerId,
    int? regionId,
  }) async {
    try {
      await _apiClient.ensureFreshAccessToken();
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('description', description);
      field('summary', summary);
      field('slug', slug);
      field('course_type', courseType);
      field('category', category);
      field('level', level);
      field('duration', duration);
      field('capacity', capacity);
      field('meeting_link', meetingLink);
      field('address', address);
      field('is_free', isFree);
      field('price', isFree ? '0' : price);
      field('status', status);
      field('unlock_sequentially', unlockSequentially);
      field('is_active', isActive);
      field('start_at', startAtIso);
      field('end_at', endAtIso);
      field('publish_at', publishAtIso);
      field('intro_video_duration', introVideoDuration);
      for (final tagId in tagIds) {
        formData.fields.add(MapEntry('tag_ids', tagId.toString()));
      }

      final coverPart = await _anyMultipart(coverImage);
      if (coverPart != null) {
        formData.files.add(MapEntry('cover_image', coverPart));
      }
      final videoPart = await _anyMultipart(introVideo);
      if (videoPart != null) {
        formData.files.add(MapEntry('intro_video', videoPart));
      }
      final thumbPart = await _anyMultipart(introVideoThumbnail);
      if (thumbPart != null) {
        formData.files.add(MapEntry('intro_video_thumbnail', thumbPart));
      }

      final response = await _apiClient.dio.post(
        '$_base/courses/',
        data: formData,
        queryParameters: _scope(centerId: centerId, regionId: regionId),
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          // کاور/ویدیو معرفی ممکن است از ۴۵ثانیه پیش‌فرض بیشتر طول بکشد
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': Course.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش دوره — partial multipart
  Future<Map<String, dynamic>> updateCourse({
    required int id,
    String? title,
    String? description,
    String? summary,
    String? slug,
    int? courseType,
    int? category,
    bool clearCategory = false,
    String? level,
    int? duration,
    int? capacity,
    String? meetingLink,
    String? address,
    bool? isFree,
    String? price,
    String? status,
    bool? unlockSequentially,
    bool? isActive,
    String? startAtIso,
    String? endAtIso,
    String? publishAtIso,
    List<int>? tagIds,
    XFile? coverImage,
    XFile? introVideo,
    XFile? introVideoThumbnail,
    int? introVideoDuration,
    bool clearCoverImage = false,
    bool clearIntroVideo = false,
    bool clearIntroVideoThumbnail = false,
    int? centerId,
    int? regionId,
  }) async {
    try {
      await _apiClient.ensureFreshAccessToken();
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('description', description);
      field('summary', summary);
      field('slug', slug);
      field('course_type', courseType);
      if (clearCategory) {
        field('category', '');
      } else if (category != null) {
        field('category', category);
      }
      field('level', level);
      field('duration', duration);
      field('capacity', capacity);
      field('meeting_link', meetingLink);
      field('address', address);
      field('is_free', isFree);
      // رایگان → قیمت صفر؛ جلوگیری از ارسال قیمت قدیمی
      field('price', isFree == true ? '0' : price);
      field('status', status);
      field('unlock_sequentially', unlockSequentially);
      field('is_active', isActive);
      field('start_at', startAtIso);
      field('end_at', endAtIso);
      field('publish_at', publishAtIso);
      field('intro_video_duration', introVideoDuration);
      if (clearCoverImage) field('clear_cover_image', true);
      if (clearIntroVideo) field('clear_intro_video', true);
      if (clearIntroVideoThumbnail) {
        field('clear_intro_video_thumbnail', true);
      }
      if (tagIds != null) {
        for (final tagId in tagIds) {
          formData.fields.add(MapEntry('tag_ids', tagId.toString()));
        }
      }

      final coverPart = await _anyMultipart(coverImage);
      if (coverPart != null) {
        formData.files.add(MapEntry('cover_image', coverPart));
      }
      final videoPart = await _anyMultipart(introVideo);
      if (videoPart != null) {
        formData.files.add(MapEntry('intro_video', videoPart));
      }
      final thumbPart = await _anyMultipart(introVideoThumbnail);
      if (thumbPart != null) {
        formData.files.add(MapEntry('intro_video_thumbnail', thumbPart));
      }

      final response = await _apiClient.dio.patch(
        '$_base/courses/$id/',
        data: formData,
        queryParameters: _scope(centerId: centerId, regionId: regionId),
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': Course.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📎 فایل‌های عمومی دوره — /course/courses/{id}/files/ + /course/course-files/{id}/
  // ============================================================

  Future<Map<String, dynamic>> getCourseFiles(
    int courseId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/$courseId/files/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        final items = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(CourseFile.fromJson)
                .toList()
            : <CourseFile>[];
        return {'success': true, 'data': items};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createCourseFile({
    required int courseId,
    required String title,
    required XFile file,
    required String fileType, // image/video/... (serializer با MIME چک می‌کند)
    bool isDownloadable = true,
    bool isPreview = false,
    int? duration,
    String? description,
    int? sortOrder,
    int? centerId,
    int? regionId,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final formData = FormData();
      formData.fields.add(MapEntry('title', title));
      formData.fields.add(MapEntry('file_type', fileType));
      formData.fields.add(MapEntry('is_downloadable', isDownloadable.toString()));
      formData.fields.add(MapEntry('is_preview', isPreview.toString()));
      if (duration != null) {
        formData.fields.add(MapEntry('duration', duration.toString()));
      }
      if (description != null && description.isNotEmpty) {
        formData.fields.add(MapEntry('description', description));
      }
      if (sortOrder != null) {
        formData.fields.add(MapEntry('sort_order', sortOrder.toString()));
      }
      final part = await _anyMultipart(file);
      if (part == null) {
        return {'success': false, 'error': 'فایل انتخاب نشده است'};
      }
      formData.files.add(MapEntry('file', part));
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/files/',
        data: formData,
        queryParameters: _scope(centerId: centerId, regionId: regionId),
        onSendProgress: onSendProgress,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseFile.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ثبت درخت سرفصل موقت (ساخته‌شده قبل از ذخیرهٔ دوره) — ریشه‌ها بدون
  /// والد، فرزندان با شناسهٔ سروری والد. زیردرختِ ناموفق در `remaining`
  /// برمی‌گردد تا با تلاش مجدد پاک نشود.
  Future<Map<String, dynamic>> createSyllabusTree({
    required int courseId,
    required List<SyllabusNode> nodes,
    int? centerId,
    int? regionId,
  }) async {
    final remaining = <SyllabusNode>[];
    final errors = <String>[];
    final idMap = <int, int>{};
    var created = 0;

    Future<bool> walk(SyllabusNode n, int? parent) async {
      final res = await createSyllabusItem(
        courseId: courseId,
        title: n.title,
        type: n.type,
        parent: parent,
        content: n.content,
        duration: n.duration,
        isPreview: n.isPreview,
        centerId: centerId,
        regionId: regionId,
      );
      if (res['success'] != true) {
        errors.add(res['error']?.toString() ?? 'خطا در ثبت «${n.title}»');
        return false;
      }
      created++;
      final serverId = (res['data'] as SyllabusNode?)?.id;
      if (serverId != null) idMap[n.id] = serverId;
      for (final c in n.children) {
        if (!await walk(c, serverId)) return false;
      }
      return true;
    }

    for (final root in nodes) {
      if (!await walk(root, null)) {
        remaining.add(root);
      }
    }
    return {
      'success': errors.isEmpty,
      'created': created,
      'remaining': remaining,
      'idMap': idMap,
      if (errors.isNotEmpty) 'error': errors.first,
    };
  }

  /// ویرایش متادیتای فایل دوره — PATCH course-files/{id}/
  /// (جایگزینی بایت فایل عمداً پشتیبانی نمی‌شود: mime_type/file_size
  ///  در PATCH دوباره محاسبه نمی‌شوند — برای فایل جدید، حذف + آپلود مجدد)
  Future<Map<String, dynamic>> updateCourseFile({
    required int id,
    String? title,
    String? description,
    int? duration,
    bool? isDownloadable,
    bool? isPreview,
    int? sortOrder,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/course-files/$id/',
        data: {
          if (title != null) 'title': title,
          if (description != null) 'description': description,
          if (duration != null) 'duration': duration,
          if (isDownloadable != null) 'is_downloadable': isDownloadable,
          if (isPreview != null) 'is_preview': isPreview,
          if (sortOrder != null) 'sort_order': sortOrder,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseFile.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteCourseFile(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/course-files/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  Future<Map<String, dynamic>> deleteCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/courses/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': null};
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🔄 اکشن‌های وضعیت — POST courses/{id}/publish|suspend|archive|restore/
  // ============================================================

  Future<Map<String, dynamic>> _statusAction(
    int id,
    String action, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      await _apiClient.ensureFreshAccessToken();
      final response = await _apiClient.dio.post(
        '$_base/courses/$id/$action/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': Course.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> publishCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) =>
      _statusAction(id, 'publish', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> suspendCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) =>
      _statusAction(id, 'suspend', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> archiveCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) =>
      _statusAction(id, 'archive', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> restoreCourse(
    int id, {
    int? centerId,
    int? regionId,
  }) =>
      _statusAction(id, 'restore', centerId: centerId, regionId: regionId);

  // ============================================================
  // 🌳 سرفصل‌ها (درخت سیلابس)
  // ============================================================

  /// درخت سرفصل — برای غیرمجاز فقط آیتم‌های preview برمی‌گردد
  Future<Map<String, dynamic>> getSyllabus(
    int courseId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/$courseId/syllabus/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        final nodes = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(SyllabusNode.fromJson)
                .toList()
            : (data is Map && data['results'] is List)
                ? (data['results'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(SyllabusNode.fromJson)
                    .toList()
                : <SyllabusNode>[];
        return {'success': true, 'data': nodes};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createSyllabusItem({
    required int courseId,
    required String title,
    required String type, // section/lesson/text/quiz
    int? parent,
    String? content,
    int? sortOrder,
    int? duration,
    bool isPreview = false,
    bool isActive = true,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/syllabus/',
        data: {
          'title': title,
          'type': type,
          if (parent != null) 'parent': parent,
          if (content != null && content.isNotEmpty) 'content': content,
          if (sortOrder != null) 'sort_order': sortOrder,
          if (duration != null) 'duration': duration,
          'is_preview': isPreview,
          'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': SyllabusNode.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش سرفصل — `parent` فقط وقتی صریحاً ارسال می‌شود که کاربر
  /// والد را عوض کرده باشد (ارسال همیشه‌ی parent=null نود را یتیم می‌کرد)
  Future<Map<String, dynamic>> updateSyllabusItem({
    required int id,
    String? title,
    String? content,
    String? type,
    int? parent,
    bool clearParent = false,
    int? sortOrder,
    int? duration,
    bool? isPreview,
    bool? isActive,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/syllabus/$id/',
        data: {
          if (title != null) 'title': title,
          if (content != null) 'content': content,
          if (type != null) 'type': type,
          if (clearParent) 'parent': null,
          if (parent != null) 'parent': parent,
          if (sortOrder != null) 'sort_order': sortOrder,
          if (duration != null) 'duration': duration,
          if (isPreview != null) 'is_preview': isPreview,
          if (isActive != null) 'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': SyllabusNode.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteSyllabusItem(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/syllabus/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  /// Reorder — POST courses/{courseId}/syllabus/reorder/
  /// items: [{id, sort_order}] یا [{id, parent_id, sort_order}]
  Future<Map<String, dynamic>> reorderSyllabus(
    int courseId,
    List<Map<String, dynamic>> items, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/syllabus/reorder/',
        data: {'items': items},
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  // ============================================================
  // 📎 فایل‌های سرفصل
  // ============================================================

  Future<Map<String, dynamic>> getSyllabusFiles(
    int syllabusId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/syllabus/$syllabusId/files/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        final files = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(CourseFile.fromJson)
                .toList()
            : (data is Map && data['results'] is List)
                ? (data['results'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(CourseFile.fromJson)
                    .toList()
                : <CourseFile>[];
        return {'success': true, 'data': files};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// آپلود فایل سرفصل — multipart (video/pdf/...)
  Future<Map<String, dynamic>> uploadSyllabusFile({
    required int syllabusId,
    required XFile file,
    required String title,
    required String fileType, // pdf/image/audio/video/document/archive/other
    int? duration, // ثانیه — برای video/audio
    String? description,
    bool isDownloadable = false,
    bool isPreview = false,
    int sortOrder = 0,
    int? centerId,
    int? regionId,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final filePart = await _anyMultipart(file);
      if (filePart == null) {
        return {'success': false, 'error': 'فایل انتخاب نشده است'};
      }
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('file_type', fileType);
      field('duration', duration);
      field('description', description);
      field('is_downloadable', isDownloadable);
      field('is_preview', isPreview);
      field('sort_order', sortOrder);
      formData.files.add(MapEntry('file', filePart));

      final response = await _apiClient.dio.post(
        '$_base/syllabus/$syllabusId/files/',
        data: formData,
        queryParameters: _scope(centerId: centerId, regionId: regionId),
        onSendProgress: onSendProgress,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseFile.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateSyllabusFile({
    required int id,
    String? title,
    String? description,
    int? duration,
    bool? isDownloadable,
    bool? isPreview,
    int? sortOrder,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/syllabus-files/$id/',
        data: {
          if (title != null) 'title': title,
          if (description != null) 'description': description,
          if (duration != null) 'duration': duration,
          if (isDownloadable != null) 'is_downloadable': isDownloadable,
          if (isPreview != null) 'is_preview': isPreview,
          if (sortOrder != null) 'sort_order': sortOrder,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseFile.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteSyllabusFile(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/syllabus-files/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  // ============================================================
  // 📂 دسته‌بندی‌ها
  // ============================================================

  Future<Map<String, dynamic>> getCategories({
    String? search,
    int? page,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/course-categories/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (page != null && page > 1) 'page': page,
          ..._scope(centerId: centerId, regionId: regionId),
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, CourseCategory.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// همه دسته‌بندی‌ها (برای dropdown/درخت — صفحات را تا انتها می‌خواند)
  Future<Map<String, dynamic>> getAllCategories({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final all = <CourseCategory>[];
      var page = 1;
      while (true) {
        final result = await getCategories(
          page: page,
          centerId: centerId,
          regionId: regionId,
        );
        if (result['success'] != true) return result;
        final pg = result['data'] as CoursePaginated<CourseCategory>;
        all.addAll(pg.results);
        if (!pg.hasNext || page >= 50) break;
        page++;
      }
      return {'success': true, 'data': all};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createCategory({
    required String title,
    String? slug,
    int? parent,
    String? icon,
    int sortOrder = 0,
    bool isActive = true,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/course-categories/',
        data: {
          'title': title,
          if (slug != null && slug.isNotEmpty) 'slug': slug,
          if (parent != null) 'parent': parent,
          if (icon != null && icon.isNotEmpty) 'icon': icon,
          'sort_order': sortOrder,
          'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseCategory.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateCategory({
    required int id,
    String? title,
    int? parent,
    String? icon,
    int? sortOrder,
    bool? isActive,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/course-categories/$id/',
        data: {
          if (title != null) 'title': title,
          'parent': parent,
          if (icon != null) 'icon': icon,
          if (sortOrder != null) 'sort_order': sortOrder,
          if (isActive != null) 'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseCategory.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteCategory(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/course-categories/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': null};
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🏷 انواع دوره و برچسب‌ها
  // ============================================================

  Future<Map<String, dynamic>> getCourseTypes({
    String? type,
    int? page,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/course-types/',
        queryParameters: {
          if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
          if (page != null && page > 1) 'page': page,
          ..._scope(centerId: centerId, regionId: regionId),
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, CourseType.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// همه انواع دوره (برای دیالوگ انتخاب نوع)
  Future<Map<String, dynamic>> getAllCourseTypes({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final all = <CourseType>[];
      var page = 1;
      while (true) {
        final result = await getCourseTypes(
          page: page,
          centerId: centerId,
          regionId: regionId,
        );
        if (result['success'] != true) return result;
        final pg = result['data'] as CoursePaginated<CourseType>;
        all.addAll(pg.results);
        if (!pg.hasNext || page >= 50) break;
        page++;
      }
      return {'success': true, 'data': all};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getTags({
    String? search,
    int? page,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/course-tags/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (page != null && page > 1) 'page': page,
          ..._scope(centerId: centerId, regionId: regionId),
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, CourseTag.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// همه برچسب‌ها
  Future<Map<String, dynamic>> getAllTags({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final all = <CourseTag>[];
      var page = 1;
      while (true) {
        final result = await getTags(
          page: page,
          centerId: centerId,
          regionId: regionId,
        );
        if (result['success'] != true) return result;
        final pg = result['data'] as CoursePaginated<CourseTag>;
        all.addAll(pg.results);
        if (!pg.hasNext || page >= 50) break;
        page++;
      }
      return {'success': true, 'data': all};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ایجاد برچسب جدید — POST /course/course-tags/
  Future<Map<String, dynamic>> createTag({
    required String name,
    String? slug,
    bool isActive = true,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/course-tags/',
        data: {
          'name': name,
          if (slug != null && slug.isNotEmpty) 'slug': slug,
          'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseTag.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// اتصال برچسب به دوره — POST courses/{id}/tags/ {tag_ids: [...]}
  Future<Map<String, dynamic>> attachTags(
    int courseId,
    List<int> tagIds, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/tags/',
        data: {'tag_ids': tagIds},
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  /// حذف برچسب از دوره — DELETE courses/{id}/tags/{tagId}/
  Future<Map<String, dynamic>> detachTag(
    int courseId,
    int tagId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/courses/$courseId/tags/$tagId/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  // ============================================================
  // 👨‍🏫 مدرسین
  // ============================================================

  Future<Map<String, dynamic>> getInstructors(
    int courseId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/courses/$courseId/instructors/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        final list = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(CourseInstructor.fromJson)
                .toList()
            : (data is Map && data['results'] is List)
                ? (data['results'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(CourseInstructor.fromJson)
                    .toList()
                : <CourseInstructor>[];
        return {'success': true, 'data': list};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addInstructor({
    required int courseId,
    required int userId,
    String role = 'assistant',
    int sortOrder = 0,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/instructors/',
        // serializer فیلد نوشتنی‌اش `user` است (نه user_id)
        data: {'user': userId, 'role': role, 'sort_order': sortOrder},
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseInstructor.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateInstructor({
    required int id,
    String? role,
    int? sortOrder,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/course-instructors/$id/',
        data: {
          if (role != null) 'role': role,
          if (sortOrder != null) 'sort_order': sortOrder,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseInstructor.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> removeInstructor(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/course-instructors/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  /// Reorder مدرسین — POST courses/{id}/instructors/reorder/ {items: [...]}
  Future<Map<String, dynamic>> reorderInstructors(
    int courseId,
    List<Map<String, dynamic>> items, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/courses/$courseId/instructors/reorder/',
        data: {'items': items},
        queryParameters: _scope(centerId: centerId, regionId: regionId),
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

  // ============================================================
  // 🛒 سبد خرید
  // ============================================================

  Map<String, dynamic> _cartHeaders(String? sessionKey) => {
        if (sessionKey != null && sessionKey.isNotEmpty)
          kCartSessionHeader: sessionKey,
      };

  /// سبد فعلی — کاربر لاگین‌شده یا مهمان (با X-Session-Key)
  /// اگر مهمان بدون هدر باشد بک‌اند cart جدید می‌سازد و session_key
  /// را در پاسخ برمی‌گرداند (data.session_key) تا کلاینت ذخیره کند.
  Future<Map<String, dynamic>> getCart({String? sessionKey}) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/cart/',
        options: Options(headers: _cartHeaders(sessionKey)),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CartModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// افزودن دوره به سبد
  Future<Map<String, dynamic>> addToCart({
    required int courseId,
    String? sessionKey,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/cart/items/',
        data: {'course_id': courseId},
        options: Options(headers: _cartHeaders(sessionKey)),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CartModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// افزودن آزمون به سبد
  Future<Map<String, dynamic>> addExamToCart({
    required int examId,
    String? sessionKey,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/cart/items/',
        data: {'exam_id': examId},
        options: Options(headers: _cartHeaders(sessionKey)),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CartModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// حذف آیتم از سبد
  Future<Map<String, dynamic>> removeCartItem({
    required int itemId,
    String? sessionKey,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/cart/items/$itemId/',
        options: Options(headers: _cartHeaders(sessionKey)),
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

  /// خالی کردن سبد
  Future<Map<String, dynamic>> clearCart({String? sessionKey}) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/cart/clear/',
        options: Options(headers: _cartHeaders(sessionKey)),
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

  /// ادغام سبد مهمان با سبد کاربر پس از login — هدر X-Session-Key الزامی
  Future<Map<String, dynamic>> mergeCart({required String sessionKey}) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/cart/merge/',
        options: Options(headers: {kCartSessionHeader: sessionKey}),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CartModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🧾 سفارش‌ها و Checkout
  // ============================================================

  /// Checkout سبد کاربر احراز هویت‌شده
  /// خروجی: CheckoutResultModel (پرداخت pending یا ثبت‌نام مستقیم برای رایگان)
  Future<Map<String, dynamic>> checkout() async {
    try {
      final response = await _apiClient.dio.post('$_base/orders/checkout/');
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CheckoutResultModel.fromJson(
            Map<String, dynamic>.from(data),
          ),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// جزئیات یک سفارش (شامل items با snapshot قیمت)

  /// وضعیت ثبت‌نام کاربر در یک دوره — GET courses/{id}/my-enrollment/
  Future<Map<String, dynamic>> getMyEnrollment(int courseId) async {
    try {
      final response = await _apiClient.dio
          .get('$_base/courses/$courseId/my-enrollment/');
      final data = response.data;
      if (_ok(data)) {
        if (data is Map) {
          var map = Map<String, dynamic>.from(data);
          // اینترسپتور فقط وقتی data!=null پاکت {success,data} را باز می‌کند؛
          // پاسخ «ثبت‌نامی وجود ندارد» کل پاکت با data تهی است. بدون این
          // بازکردن، کلید id نبود → EnrollmentModel با id=0 → enrollments/0/401.
          if (map.containsKey('success') && map.containsKey('data')) {
            final inner = map['data'];
            if (inner is Map) {
              map = Map<String, dynamic>.from(inner);
            } else {
              return {'success': true, 'data': null};
            }
          }
          // EnrollmentDetailSerializer — progress را merge می‌کند
          if (map['progress'] is Map &&
              !map.containsKey('progress_percent')) {
            final p = Map<String, dynamic>.from(map['progress'] as Map);
            map['progress_percent'] = p['progress_percent'];
            map['total_items'] = p['total_items'];
            map['completed_items'] = p['completed_items'];
          }
          return {
            'success': true,
            'data': map,
          };
        }
        return {'success': true, 'data': null};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ثبت‌نام مستقیم دوره رایگان — POST courses/{id}/enroll/
  Future<Map<String, dynamic>> enrollFree(int courseId) async {
    try {
      final response = await _apiClient.dio
          .post('$_base/courses/$courseId/enroll/');
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': EnrollmentModel.fromJson(
              Map<String, dynamic>.from(data)),
        };
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getOrder(int id) async {
    try {
      final response = await _apiClient.dio.get('$_base/orders/$id/');
      final data = response.data;
      if (_ok(data) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        final items = map['items'] is List
            ? (map['items'] as List)
                .whereType<Map<String, dynamic>>()
                .map(OrderItemModel.fromJson)
                .toList()
            : <OrderItemModel>[];
        return {
          'success': true,
          'data': {
            'order': OrderModel.fromJson(map),
            'items': items,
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

  /// لیست سفارش‌های کاربر
  Future<Map<String, dynamic>> getOrders({int? page, String? status}) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/orders/',
        queryParameters: {
          if (page != null && page > 1) 'page': page,
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, OrderModel.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 💳 پرداخت
  // ============================================================

  /// لیست پرداخت‌ها — کاربر عادی فقط خودش؛ Staff همه
  Future<Map<String, dynamic>> getPayments({
    int? page,
    String? status,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/payments/',
        queryParameters: {
          if (page != null && page > 1) 'page': page,
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, PaymentModel.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
  /// Verify پرداخت — همیشه Server-to-Server سمت بک‌اند با Gateway؛
  /// FakeGateway فعلی با data={'simulate':'success'|'failure'} شبیه‌سازی می‌شود.
  Future<Map<String, dynamic>> verifyPayment({
    required int paymentId,
    Map<String, dynamic>? gatewayData,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/payments/$paymentId/verify/',
        data: gatewayData ?? const {'simulate': 'success'},
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': PaymentModel.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست ثبت‌نام‌ها — staff/superuser همه؛ کاربر فقط خودش.
  /// فیلترها: status (pending/active/completed/cancelled/expired)،
  /// q (نام/نام‌کاربری/عنوان دوره)، course (شناسه دوره).
  Future<Map<String, dynamic>> getEnrollments({
    int? page,
    String? status,
    String? q,
    int? course,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/',
        queryParameters: {
          if (page != null && page > 1) 'page': page,
          if (status != null && status.isNotEmpty) 'status': status,
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (course != null) 'course': course,
        },
      );
      final data = response.data;
      if (_ok(data)) {
        return {
          'success': true,
          'data': CoursePaginated.fromData(data, EnrollmentModel.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// جزئیات یک ثبت‌نام — GET enrollments/{id}/
  /// پاسخ EnrollmentDetailSerializer است: ids، تاریخ‌های دقیق و
  /// progress (آیتم‌ها + درصد). کاربر عادی فقط ثبت‌نام خودش را می‌بیند.
  Future<Map<String, dynamic>> getEnrollmentDetail(int enrollmentId) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/$enrollmentId/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': EnrollmentModel.fromJson(
            Map<String, dynamic>.from(data),
          ),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// پیشرفت یک ثبت‌نام — GET enrollments/{id}/progress/
  Future<Map<String, dynamic>> getEnrollmentProgress(int enrollmentId) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/$enrollmentId/progress/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': _mapCourseProgress(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// پیشرفت ویدئوهای یک ثبت‌نام — دقیقه تماشاشده
  /// GET enrollments/{id}/video-progress/
  Future<Map<String, dynamic>> getVideoProgress(int enrollmentId) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/$enrollmentId/video-progress/',
      );
      final data = response.data;
      if (_ok(data)) {
        final raw = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : const []);
        final items = <VideoProgressModel>[];
        for (final e in raw) {
          if (e is Map) {
            items.add(
              VideoProgressModel.fromJson(Map<String, dynamic>.from(e)),
            );
          }
        }
        return {'success': true, 'data': items};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تکمیل یک سرفصل/جلسه — POST enrollments/{id}/syllabus/{sid}/complete/
  /// خروجی data: پیشرفت تازه دوره (تطابق با پاسخ واقعی بک‌اند)
  Future<Map<String, dynamic>> completeSyllabus({
    required int enrollmentId,
    required int syllabusId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/enrollments/$enrollmentId/syllabus/$syllabusId/complete/',
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        return {
          'success': true,
          'message': ResponseHelper.getMessage(data),
          'data': _mapCourseProgress(map),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// نشان‌کردن جلسه — POST enrollments/{id}/bookmark/
  /// syllabusId=null یعنی حذف نشان. خروجی data: پیشرفت تازه دوره.
  Future<Map<String, dynamic>> setBookmark({
    required int enrollmentId,
    int? syllabusId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/enrollments/$enrollmentId/bookmark/',
        data: {'syllabus_id': syllabusId},
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        return {
          'success': true,
          'message': ResponseHelper.getMessage(data),
          'data': _mapCourseProgress(map),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ثبت پیشرفت تماشای ویدئو (ایدمپوتنت سرور) —
  /// POST enrollments/{id}/video-progress/{fileId}/ {last_position, watched_seconds}
  Future<Map<String, dynamic>> reportVideoProgress({
    required int enrollmentId,
    required int syllabusFileId,
    required int lastPosition,
    required int watchedSeconds,
    int? duration,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/enrollments/$enrollmentId/video-progress/$syllabusFileId/',
        data: {
          'last_position': lastPosition,
          'watched_seconds': watchedSeconds,
          // طول واقعی مدیا از پلیر — فقط وقتی سرور duration فایل را ندارد
          // استفاده می‌شود تا درصد/تکمیل قابل محاسبه باشد.
          if (duration != null && duration > 0) 'duration': duration,
        },
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        // پاسخ سرور تودرتو است: {video_progress, course_progress}
        final vp = map['video_progress'] is Map
            ? Map<String, dynamic>.from(map['video_progress'] as Map)
            : map;
        return {
          'success': true,
          'data': VideoProgressModel.fromJson(vp),
          // پیشرفت تازهٔ کل دوره از پاسخ سرور — برای به‌روز نگه‌داشتن
          // «پیشرفت کل دوره» بدون نیاز به درخواست جداگانه.
          if (map['course_progress'] is Map)
            'course_progress': Map<String, dynamic>.from(
                map['course_progress'] as Map),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// آدرس پخش امضاشده و کوتاه‌مدت برای ویدئوی یک جلسه —
  /// GET enrollments/{id}/stream-url/{fileId}/ → {url, expires_in}
  /// خطای دسترسی با کد ماشین‌خوان (errors.code) برمی‌گردد تا UI
  /// «قفل/انقضا/لغو» را از «خطای شبکه» تشخیص دهد.
  Future<Map<String, dynamic>> getLessonStreamUrl({
    required int enrollmentId,
    required int fileId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/$enrollmentId/stream-url/$fileId/',
      );
      final data = response.data;
      if (_ok(data)) {
        // پاکت ممکن است باز نشده باشد: {success,data:{url,...}} یا خودِ {url,...}
        final payload = data is Map && data.containsKey('url')
            ? data
            : (data is Map ? data['data'] : null);
        if (payload is Map) {
          final url = (payload['url'] ?? '').toString();
          if (url.isNotEmpty) {
            final expiresIn = (payload['expires_in'] is num)
                ? (payload['expires_in'] as num).toInt()
                : int.tryParse('${payload['expires_in']}') ?? 600;
            return {
              'success': true,
              'data': {'url': url, 'expires_in': expiresIn},
            };
          }
        }
        return {'success': false, 'error': 'آدرس پخش دریافت نشد'};
      }
      return {
        'success': false,
        'error': ResponseHelper.getMessage(data),
        if (ResponseHelper.getErrors(data) != null)
          'errors': ResponseHelper.getErrors(data),
      };
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// آدرس دانلودِ امضاشده و کوتاه‌مدت برای فایلِ غیرِویدئویی جلسه —
  /// GET enrollments/{id}/download-url/{fileId}/ → {url, expires_in}
  /// فقط فایل‌های غیرِویدئویی (PDF/جزوه/...) قابل دانلود هستند؛ ویدئوها
  /// تنها از مسیر پخش (stream-url) در دسترس‌اند و هرگز لینک دانلود نمی‌گیرند.
  Future<Map<String, dynamic>> getLessonDownloadUrl({
    required int enrollmentId,
    required int fileId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/enrollments/$enrollmentId/download-url/$fileId/',
      );
      final data = response.data;
      if (_ok(data)) {
        final payload = data is Map && data.containsKey('url')
            ? data
            : (data is Map ? data['data'] : null);
        if (payload is Map) {
          final url = (payload['url'] ?? '').toString();
          if (url.isNotEmpty) {
            final expiresIn = (payload['expires_in'] is num)
                ? (payload['expires_in'] as num).toInt()
                : int.tryParse('${payload['expires_in']}') ?? 900;
            return {
              'success': true,
              'data': {'url': url, 'expires_in': expiresIn},
            };
          }
        }
        return {'success': false, 'error': 'آدرس دانلود دریافت نشد'};
      }
      return {
        'success': false,
        'error': ResponseHelper.getMessage(data),
        if (ResponseHelper.getErrors(data) != null)
          'errors': ResponseHelper.getErrors(data),
      };
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🏷 انواع دوره — CRUD (مدیریت از دیالوگ)
  // ============================================================

  Future<Map<String, dynamic>> createCourseType({
    required String title,
    required String code,
    required String type,
    bool isActive = true,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/course-types/',
        data: {
          'title': title,
          'code': code,
          'type': type,
          'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseType.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateCourseType({
    required int id,
    String? title,
    String? type,
    bool? isActive,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/course-types/$id/',
        data: {
          if (title != null) 'title': title,
          if (type != null) 'type': type,
          if (isActive != null) 'is_active': isActive,
        },
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data) && data is Map) {
        return {
          'success': true,
          'data': CourseType.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteCourseType(
    int id, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '$_base/course-types/$id/',
        queryParameters: _scope(centerId: centerId, regionId: regionId),
      );
      final data = response.data;
      if (_ok(data)) {
        return {'success': true, 'data': null};
      }
      return _failWithData(response: data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🔧 helpers
  // ============================================================

  /// نرمال‌سازی پاسخ پیشرفت دوره — شامل last_syllabus برای ازسرگیری.
  Map<String, dynamic> _mapCourseProgress(Map<String, dynamic> map) {
    int? syllabusId(dynamic raw) {
      if (raw == null) return null;
      if (raw is Map) {
        final id = raw['id'];
        if (id is num) return id.toInt();
        return int.tryParse('${id ?? ''}');
      }
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw');
    }

    return {
      'total_items': map['total_items'],
      'completed_items': map['completed_items'],
      'progress_percent': num.tryParse(
            (map['progress_percent'] ?? '0').toString(),
          )?.toDouble() ??
          0,
      'last_accessed_at': map['last_accessed_at'],
      'last_syllabus': syllabusId(map['last_syllabus']),
      'bookmarked_syllabus': syllabusId(map['bookmarked_syllabus']),
      'started_at': map['started_at'],
      'completed_at': map['completed_at'],
    };
  }

  /// بررسی موفقیت پاسخ — بعد از strip شدن پاکت توسط ResponseInterceptor:
  /// پاسخ‌های حذف/اکشن ممکن است {} یا {'message': ...} باشند.
  bool _ok(dynamic data) {
    if (data == null) return true;
    if (data is Map<String, dynamic>) {
      if (data.isEmpty) return true;
      if (data.length == 1 && data.containsKey('message')) return true;
      if (data.containsKey('success')) return data['success'] == true;
    }
    return ResponseHelper.isSuccess(data);
  }

  static const _genericApiMessages = {
    'خطا در ارتباط با سرور',
    'خطای شبکه',
    'خطای ناشناخته',
    'خطا در عملیات',
    'خطا در انجام عملیات',
    'خطا در اعتبارسنجی داده‌ها',
    'عملیات با موفقیت انجام شد',
  };

  /// اولین متن واقعی؛ پیام‌های کلی فقط وقتی هیچ متن API/Dio دیگری نیست.
  String? _preferApiMessage(List<String?> parts) {
    String? fallback;
    for (final part in parts) {
      final text = part?.trim() ?? '';
      if (text.isEmpty || text == 'null') continue;
      fallback ??= text;
      if (!_genericApiMessages.contains(text)) return text;
    }
    return fallback;
  }

  String? _messageFromPayload(dynamic data) {
    if (data is String) {
      final text = data.trim();
      if (text.isEmpty || text.startsWith('<')) return null;
      return text;
    }
    if (data is List && data.isNotEmpty) {
      return _messageFromPayload(data.first);
    }
    if (data is! Map) return null;
    for (final key in const ['message', 'detail', 'error']) {
      final nested = _messageFromPayload(data[key]);
      if (nested != null && !_genericApiMessages.contains(nested)) {
        return nested;
      }
    }
    for (final entry in data.entries) {
      final key = entry.key.toString();
      if (key == 'success' ||
          key == 'message' ||
          key == 'detail' ||
          key == 'error' ||
          key == 'errors' ||
          key == 'status_code' ||
          key == 'statusCode') {
        continue;
      }
      final nested = _messageFromPayload(entry.value);
      if (nested != null) return nested;
    }
    return _messageFromPayload(data['errors']);
  }

  Map<String, dynamic>? _errorsFromPayload(dynamic data) {
    if (data is! Map) return null;
    final nested = data['errors'];
    if (nested is Map && nested.isNotEmpty) {
      return {for (final e in nested.entries) e.key.toString(): e.value};
    }
    final fields = <String, dynamic>{};
    for (final entry in data.entries) {
      final key = entry.key.toString();
      if (key == 'success' ||
          key == 'message' ||
          key == 'detail' ||
          key == 'error' ||
          key == 'status_code' ||
          key == 'statusCode') {
        continue;
      }
      final value = entry.value;
      if (value is List || value is String) fields[key] = value;
    }
    return fields.isEmpty ? null : fields;
  }

  Map<String, dynamic> _fail(DioException e) {
    final apiError = e.apiError;
    final body = e.response?.data;
    final error = _preferApiMessage([
          apiError?.getFirstErrorMessage(),
          _messageFromPayload(body),
          e.message,
        ]) ??
        'خطا در ارتباط با سرور';
    final fromApi = apiError?.errors;
    final errors = (fromApi != null && fromApi.isNotEmpty)
        ? fromApi
        : _errorsFromPayload(body);
    return {
      'success': false,
      'error': error,
      if (errors != null && errors.isNotEmpty) 'errors': errors,
      'statusCode': apiError?.statusCode ?? e.response?.statusCode,
    };
  }

  /// خطای منطقی با پاسخ 200/4xx که پاکت آن باز نشده (مثلاً 409)
  Map<String, dynamic> _failWithData({dynamic response}) {
    final errors = response is Map && response['errors'] != null
        ? ResponseHelper.getErrors(response)
        : _errorsFromPayload(response);
    return {
      'success': false,
      'error': _preferApiMessage([
            _messageFromPayload(response),
            ResponseHelper.getMessage(response),
          ]) ??
          'خطا در انجام عملیات',
      if (errors is Map && errors.isNotEmpty) 'errors': errors,
    };
  }

  Future<MultipartFile?> _anyMultipart(XFile? file) async {
    if (file == null) return null;
    final filename = _safeFilename(file);
    final contentType = _mediaTypeFor(filename);
    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      return MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: contentType,
      );
    }
    // XFile حافظه‌ای (FilePicker با withData) در path فقط نام فایل دارد —
    // خواندن دیسک روی آن می‌تواند به فایل هم‌نامِ cwd بخورد؛ بایت را بفرست.
    final looksRealPath =
        file.path.contains('/') || file.path.contains(r'\') || file.path.contains(':');
    if (looksRealPath) {
      try {
        return await MultipartFile.fromFile(
          file.path,
          filename: filename,
          contentType: contentType,
        );
      } catch (_) {/* به بایت‌های حافظه می‌افتیم */}
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return MultipartFile.fromBytes(
      bytes,
      filename: filename,
      contentType: contentType,
    );
  }

  /// نام فایل برای multipart — خالی یا بدون پسوند باعث رد شدن در Django می‌شود.
  String _safeFilename(XFile file) {
    final raw = (file.name).trim();
    if (raw.isNotEmpty && raw.contains('.')) return raw;
    final pathName = file.path.split(RegExp(r'[\\/]')).last.trim();
    if (pathName.isNotEmpty && pathName.contains('.')) return pathName;
    if (raw.isNotEmpty) return raw;
    if (pathName.isNotEmpty) return pathName;
    return 'upload.bin';
  }

  MediaType? _mediaTypeFor(String name) {
    final mime = lookupMimeType(name);
    return mime == null ? null : MediaType.parse(mime);
  }
}
