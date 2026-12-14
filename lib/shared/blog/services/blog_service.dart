// lib/app/services/services/blog/blog_service.dart
//
// سرویس ماژول Blog — هم‌راستا با بک‌اند Django (/api/blog/...)
// الگو مطابق AcquaintanceService:
//   - ApiClient (singleton) + ResponseHelper
//   - خروجی متدها: {'success': bool, 'data': ...} یا {'success': false, 'error': ..., 'errors': ...}
//   - ResponseInterceptor پاکت استاندارد را باز می‌کند؛ پس response.data
//     مستقیماً data (یا ساختار pagination) است.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_sections.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// با هر ثبت یا ویرایش خبر، فهرست مدیریت اخبار از صفحهٔ اول دوباره خوانده می‌شود.
final ValueNotifier<int> blogManagementListRevision = ValueNotifier<int>(0);

void notifyBlogManagementListChanged() {
  blogManagementListRevision.value++;
}

class BlogService {
  final ApiClient _apiClient = ApiClient();

  static const String _base = '/api/blog';

  // ============================================================
  // 📂 دسته‌بندی‌ها
  // ============================================================

  Future<Map<String, dynamic>> getCategories({
    String? search,
    int? page,
    bool? isActive,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/categories/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (page != null && page > 1) 'page': page,
          if (isActive != null) 'active': isActive ? '1' : '0',
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogPaginated.fromData(data, BlogCategory.fromJson),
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
  Future<Map<String, dynamic>> getAllCategories() async {
    try {
      final all = <BlogCategory>[];
      var page = 1;
      while (true) {
        final result = await getCategories(page: page);
        if (result['success'] != true) return result;
        final pg = result['data'] as BlogPaginated<BlogCategory>;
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
    int? parent,
    String? icon,
    bool isActive = true,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/categories/',
        data: {
          'title': title,
          if (parent != null) 'parent': parent,
          if (icon != null && icon.isNotEmpty) 'icon': icon,
          'is_active': isActive,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogCategory.fromJson(
            Map<String, dynamic>.from(data as Map<dynamic, dynamic>),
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

  Future<Map<String, dynamic>> updateCategory({
    required int id,
    String? title,
    int? parent,
    String? icon,
    bool? isActive,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/categories/$id/',
        data: {
          if (title != null) 'title': title,
          'parent': parent,
          if (icon != null) 'icon': icon,
          if (isActive != null) 'is_active': isActive,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogCategory.fromJson(
            Map<String, dynamic>.from(data as Map<dynamic, dynamic>),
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

  Future<Map<String, dynamic>> deleteCategory(int id) async {
    try {
      final response = await _apiClient.dio.delete('$_base/categories/$id/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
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
  // 🏷 برچسب‌ها
  // ============================================================

  Future<Map<String, dynamic>> getTags({String? search, int? page}) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/tags/',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (page != null && page > 1) 'page': page,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogPaginated.fromData(data, BlogTag.fromJson),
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
  // 📰 پست‌ها
  // ============================================================

  Future<Map<String, dynamic>> getPosts({
    String? q,
    String? search,
    bool? active,
    int? category,
    bool deep = false,
    int? page,
    String? ordering,
    String? content,
    String? key,
    CancelToken? cancelToken,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/posts/',
        queryParameters: {
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (active != null) 'active': active ? '1' : '0',
          if (category != null) 'category': category,
          if (deep) 'deep': '1',
          if (page != null && page > 1) 'page': page,
          if (ordering != null && ordering.isNotEmpty) 'ordering': ordering,
          if (content != null && content.isNotEmpty) 'content': content,
          if (key != null && key.isNotEmpty) 'key': key,
        },
        cancelToken: cancelToken,
        options: receiveTimeout == null
            ? null
            : Options(receiveTimeout: receiveTimeout),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogPaginated.fromData(data, BlogPost.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getPost(int id) async {
    try {
      final response = await _apiClient.dio.get('$_base/posts/$id/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(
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

  // ============================================================
  // 🌐 مسیرهای عمومی (read-only) — برای کاربر عادی
  // فقط پست‌های فعال و منتشرشده را برمی‌گردانند و MenuPermission ندارند
  // ============================================================

  Future<Map<String, dynamic>> getPublicPosts({
    String? q,
    int? category,
    bool deep = false,
    int? page,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/public/posts/',
        queryParameters: {
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (category != null) 'category': category,
          if (deep) 'deep': '1',
          if (page != null && page > 1) 'page': page,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogPaginated.fromData(data, BlogPost.fromJson),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getPublicPost(int id) async {
    try {
      final response = await _apiClient.dio.get('$_base/public/posts/$id/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(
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

  /// اخبار مرتبط با یک خبر (هم‌دسته یا دارای برچسب مشترک) — مسیر عمومی.
  /// مرتب‌سازی در بک‌اند انجام می‌شود: هم‌دسته‌ها اول، سپس برچسب مشترک بیشتر.
  /// خروجی data: List<BlogPost>
  Future<Map<String, dynamic>> getRelatedPosts(
    int postId, {
    int? limit,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/public/posts/$postId/related/',
        queryParameters: {if (limit != null) 'limit': limit},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': ResponseHelper.getList<BlogPost>(
            data,
            fromJson: BlogPost.fromJson,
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

  /// همه دسته‌بندی‌های فعال (برای چیپ‌های صفحه اخبار مشتری)
  Future<Map<String, dynamic>> getAllPublicCategories() async {
    try {
      final all = <BlogCategory>[];
      var page = 1;
      while (true) {
        final response = await _apiClient.dio.get(
          '$_base/public/categories/',
          queryParameters: {if (page > 1) 'page': page},
        );
        final data = response.data;
        if (!ResponseHelper.isSuccess(data)) {
          return {'success': false, 'error': ResponseHelper.getMessage(data)};
        }
        final pg = BlogPaginated.fromData(data, BlogCategory.fromJson);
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

  /// ایجاد پست — multipart به دلیل cover_image
  /// publishAtIso: رشته ISO 8601 (مثلاً 2026-09-09T10:30:00)؛ null/'' = انتشار فوری
  /// scopeCenter/scopeRegion: محدوده نمایش محتوای ثابت (Center/Region/Global).
  ///   - مقدار >0 → همان مرکز/منطقه؛ -1 → سراسری
  ///   - null → اصلاً ارسال نمی‌شود (فراخوان‌کننده‌های بی‌خبر از محدوده،
  ///     مثل فرم خبر، نباید محدودهٔ یک محتوای ثابت را بازنویسی کنند)
  Future<Map<String, dynamic>> createPost({
    required String title,
    required String body,
    required String summary,
    required String tagsText,
    required bool isActive,
    // null = ارسال نشود (بک‌اند انتشار فوری می‌کند)؛ '' هم پذیرفته می‌شود
    String? publishAtIso,
    String? expireAtIso,
    required XFile? cover,
    int? category,
    String? key,
    int? sortOrder,
    String? ctaLabel,
    String? ctaTarget,
    int? scopeCenter,
    int? scopeRegion,
  }) async {
    try {
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('summary', summary);
      field('body', body);
      field('tags_text', tagsText);
      field('is_active', isActive);
      field('publish_at', publishAtIso);
      field('expire_at', expireAtIso);
      if (category != null) field('category', category);
      field('key', key);
      field('sort_order', sortOrder);
      field('cta_label', ctaLabel);
      field('cta_target', ctaTarget);
      // محدوده نمایش محتوای ثابت (CenterContextMixin این مقادیر را می‌خواند)
      field('center_id', scopeCenter);
      field('region_id', scopeRegion);

      final coverPart = await _coverMultipart(cover);
      if (coverPart != null) {
        formData.files.add(MapEntry('cover_image', coverPart));
      }

      final response = await _apiClient.dio.post(
        '$_base/posts/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(
            Map<String, dynamic>.from(data),
          ),
        };
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش پست — partial (فقط فیلدهای ارسال‌شده تغییر می‌کنند؛
  /// اگر cover ارسال نشود تصویر قبلی حفظ می‌شود)
  /// scopeCenter/scopeRegion: محدوده نمایش محتوای ثابت (مانند createPost؛
  ///   null = ارسال نشود و محدودهٔ فعلی دست‌نخورده بماند)
  Future<Map<String, dynamic>> updatePost({
    required int id,
    String? title,
    String? body,
    String? summary,
    String? tagsText,
    bool? isActive,
    String? publishAtIso,
    String? expireAtIso,
    int? category,
    bool clearCategory = false,
    XFile? cover,
    String? key,
    int? sortOrder,
    String? ctaLabel,
    String? ctaTarget,
    int? scopeCenter,
    int? scopeRegion,
  }) async {
    try {
      final formData = FormData();
      void field(String key, Object? value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      }

      field('title', title);
      field('summary', summary);
      field('body', body);
      field('tags_text', tagsText);
      field('is_active', isActive);
      field('publish_at', publishAtIso);
      // expireAtIso == '' → پاک‌سازی انقضا (سرور رشته خالی را null می‌گیرد)
      field('expire_at', expireAtIso);
      field('key', key);
      field('sort_order', sortOrder);
      field('cta_label', ctaLabel);
      field('cta_target', ctaTarget);
      field('center_id', scopeCenter);
      field('region_id', scopeRegion);
      if (clearCategory) {
        field('category', '');
      } else if (category != null) {
        field('category', category);
      }

      final coverPart = await _coverMultipart(cover);
      if (coverPart != null) {
        formData.files.add(MapEntry('cover_image', coverPart));
      }

      final response = await _apiClient.dio.patch(
        '$_base/posts/$id/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(
            Map<String, dynamic>.from(data),
          ),
        };
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deletePost(int id) async {
    try {
      final response = await _apiClient.dio.delete('$_base/posts/$id/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': null};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تکثیر پست از همان اکشن بلاگ (نسخه پیش‌نویس)
  Future<Map<String, dynamic>> duplicatePost(int id) async {
    try {
      final response = await _apiClient.dio.post('$_base/posts/$id/duplicate/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Toggle like/unlike for a post (requires authentication)
  Future<Map<String, dynamic>> toggleLike(int postId) async {
    try {
      final response = await _apiClient.dio.post('$_base/posts/$postId/like/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': data};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🧱 محتوای ثابت — همان API عمومی بلاگ (بدون endpoint موازی)
  //   resolve: Center → Region → Global (بک‌اند) + center/region
  //   از سمت کلاینت پاس داده می‌شود.
  // ============================================================

  /// رجیستری بخش‌های محتوای ثابت: صفحه → بخش‌ها + وضعیت محتوای فعلی.
  /// یک request برای کل تب «محتوای ثابت» (قانون #۵۰).
  /// خروجی data: List<StaticPage>
  /// خروجی type_labels: Map<String, String> — برچسب فارسی نوع ارائه که
  ///   بک‌اند با `type_label` می‌فرستد (قانون #۶۲). کلاینت در صورت نبود آن
  ///   برچسب، از برچسب محلی `ContentPresentationType.label` استفاده می‌کند.
  Future<Map<String, dynamic>> getStaticSections({
    int centerId = -1,
    int regionId = -1,
    String? pageId,
    String? key,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/posts/static-sections/',
        queryParameters: {
          if (centerId != -1) 'center_id': centerId,
          if (regionId != -1) 'region_id': regionId,
          if (pageId != null && pageId.isNotEmpty && pageId != 'all')
            'page_id': pageId,
          if (key != null && key.trim().isNotEmpty) 'key': key.trim(),
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        // ResponseInterceptor پوشش {success,data} را باز کرده؛ این‌جا مستقیم «pages»
        final pages = (data['pages'] as List?) ?? const [];
        final pageIndexRaw = (data['page_index'] as List?) ?? const [];
        final typeLabels = <String, String>{};
        for (final page in pages) {
          if (page is! Map) continue;
          for (final section in (page['sections'] as List? ?? const [])) {
            if (section is! Map) continue;
            final k = section['key']?.toString() ?? '';
            final label = section['type_label']?.toString() ?? '';
            if (k.isNotEmpty && label.isNotEmpty) typeLabels[k] = label;
          }
        }
        return {
          'success': true,
          'data': pages
              .map((e) => StaticPage.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(),
          // فهرست همهٔ صفحه‌ها برای چیپ‌ها (بدون بخش) — وقتی page_id فیلتر شده
          'page_index': pageIndexRaw
              .whereType<Map>()
              .map((e) => StaticPage.fromJson({
                    ...Map<String, dynamic>.from(e),
                    'sections': const [],
                  }))
              .toList(),
          'type_labels': typeLabels,
          // دامنه‌ای که بک‌اند رجیستری را برایش resolve کرده (اختیاری در پاسخ‌های قدیمی)
          'scope': StaticScopeInfo.fromJson(data['scope']),
        };
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// «ساخت نسخه برای این مرکز/منطقه»: یک کپی اختصاصی از ردیف دامنهٔ دیگر
  /// می‌سازد (اکشن copy-to-scope)؛ رکورد مبدأ دست نمی‌خورد. اگر نسخه از قبل
  /// باشد همان ردیف برمی‌گردد (idempotent).
  /// خروجی data: BlogPost (نسخهٔ قابل‌ویرایش همین محدوده)
  ///
  /// centerId/regionId مثل getStaticSections ارسال می‌شوند: ادمینی که چند
  /// مرکز دارد، نسخه را در همان مرکزی می‌سازد که پنل را رویش باز کرده، نه
  /// اولین عضویتش (سرور ادعا را داخل دامنهٔ خودش می‌پذیرد).
  Future<Map<String, dynamic>> copySectionToScope(
    int postId, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/copy-to-scope/',
        queryParameters: {
          if (centerId != -1) 'center_id': centerId,
          if (regionId != -1) 'region_id': regionId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        final post = data['post'];
        if (post is Map) {
          return {
            'success': true,
            'data': BlogPost.fromJson(Map<String, dynamic>.from(post)),
            'created': data['created'] == true,
          };
        }
        return {'success': true, 'data': null};
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getStaticContent(
    String key, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/public/posts/by-key/',
        queryParameters: {
          'key': key,
          if (centerId != -1) 'center_id': centerId,
          if (regionId != -1) 'region_id': regionId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        return {
          'success': true,
          'data': BlogPost.fromJson(Map<String, dynamic>.from(data)),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// آمار زندهٔ سایت (درباره ما / خانه) — GET /api/site/stats/
  Future<Map<String, dynamic>> getSiteStats() async {
    try {
      final response = await _apiClient.dio.get('/api/site/stats/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        final raw = data['data'];
        return {
          'success': true,
          'data': raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{},
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// fetch دسته‌ای — یک request برای چند کلید (Home/Footer)
  /// خروجی data: Map<String, BlogPost?> (null = محتوایی برای آن کلید نیست)
  Future<Map<String, dynamic>> getStaticContents(
    List<String> keys, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/public/posts/by-keys/',
        queryParameters: {
          'keys': keys.join(','),
          if (centerId != -1) 'center_id': centerId,
          if (regionId != -1) 'region_id': regionId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data) && data is Map) {
        final items = <String, BlogPost?>{};
        data.forEach((k, v) {
          items[k.toString()] = v is Map
              ? BlogPost.fromJson(Map<String, dynamic>.from(v))
              : null;
        });
        return {'success': true, 'data': items};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست محتوای ثابت یک دسته (FAQ/بنرها/بخش‌ها) با resolve scope
  Future<Map<String, dynamic>> getStaticByCategory(
    int categoryId, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/public/posts/',
        queryParameters: {
          'category': categoryId,
          if (centerId != -1) 'center_id': centerId,
          if (regionId != -1) 'region_id': regionId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': BlogPaginated.fromData(data, BlogPost.fromJson),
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
  // 🖼 آپلود تصویر inline داخل متن (HTML Contract)
  // ============================================================

  /// آپلود تک‌تصویر برای درج داخل متن پست (Editor → Upload API → URL → HTML)
  /// خروجی: data.url — مسیری که باید در <img src="..."> قرار گیرد.
  Future<Map<String, dynamic>> uploadInlineImage(XFile file) async {
    try {
      final formData = FormData();
      formData.files.add(
        MapEntry('file', await _anyMultipart(file)),
      );
      final response = await _apiClient.dio.post(
        '$_base/posts/upload-inline-image/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final url = (data is Map) ? data['url']?.toString() : null;
        if (url == null || url.isEmpty) {
          return {'success': false, 'error': 'سرور آدرس تصویر را برنگرداند'};
        }
        return {'success': true, 'data': url};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 🖼 آپلود/حذف گالری تصاویر و پیوست‌ها
  // ============================================================

  Future<Map<String, dynamic>> uploadImages(
    int postId,
    List<XFile> files,
  ) async {
    try {
      final formData = FormData();
      for (final f in files) {
        formData.files.add(
          MapEntry('files', await _anyMultipart(f)),
        );
      }
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/upload-images/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final created = (data is Map && data['created'] is List)
            ? (data['created'] as List)
                .whereType<Map<String, dynamic>>()
                .map(BlogPostImage.fromJson)
                .toList()
            : <BlogPostImage>[];
        return {'success': true, 'data': created};
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> uploadAttachments(
    int postId,
    List<XFile> files,
  ) async {
    try {
      final formData = FormData();
      for (final f in files) {
        formData.files.add(
          MapEntry('files', await _anyMultipart(f)),
        );
      }
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/upload-attachments/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final created = (data is Map && data['created'] is List)
            ? (data['created'] as List)
                .whereType<Map<String, dynamic>>()
                .map(BlogPostAttachment.fromJson)
                .toList()
            : <BlogPostAttachment>[];
        return {'success': true, 'data': created};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> removeImages(
    int postId,
    List<int> ids,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/remove-images/',
        data: {'ids': ids},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': null};
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تغییر ترتیب گالری تصاویر یک پست (قانون #۲۸/#۲۹).
  /// `orderedIds` ترتیب نهایی id تصاویر است — همان چیزی که کاربر می‌بیند.
  Future<Map<String, dynamic>> reorderImages(
    int postId,
    List<int> orderedIds,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/reorder-images/',
        data: {'image_ids': orderedIds},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': null};
      }
      return _failure(data);
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> removeAttachments(
    int postId,
    List<int> ids,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/posts/$postId/remove-attachments/',
        data: {'ids': ids},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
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
  // 🔧 helpers
  // ============================================================

  Map<String, dynamic> _fail(DioException e) {
    final apiError = e.apiError;
    final message = apiError?.getFirstErrorMessage() ?? 'خطا در ارتباط با سرور';
    return {
      'success': false,
      'error': message,
      'message': message,
      if (apiError?.errors != null && apiError!.errors!.isNotEmpty)
        'errors': apiError.errors,
      'statusCode': apiError?.statusCode ?? e.response?.statusCode,
    };
  }

  /// پاسخ خطای معمولی (نه DioException) — پیام فارسی بک‌اند را در کلید
  /// `message` هم نگه می‌دارد تا دیالوگ‌ها متن سرور را نشان دهند، نه متن
  /// پیش‌فرض («خطا در ذخیره محتوا»).
  Map<String, dynamic> _failure(dynamic data) {
    final raw = (data is Map) ? data['message'] ?? data['detail'] : null;
    final message = (raw?.toString().trim() ?? '').isEmpty
        ? ResponseHelper.getMessage(data)
        : raw.toString().trim();
    final errors = ResponseHelper.getErrors(data);
    return {
      'success': false,
      'error': message,
      'message': message,
      if (errors is Map && errors.isNotEmpty) 'errors': errors,
    };
  }

  Future<MultipartFile?> _coverMultipart(XFile? cover) async {
    if (cover == null) return null;
    return _anyMultipart(cover);
  }

  Future<MultipartFile> _anyMultipart(XFile file) async {
    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      return MultipartFile.fromBytes(
        bytes,
        filename: file.name,
      );
    }
    return MultipartFile.fromFile(
      file.path,
      filename: file.name,
    );
  }
}
