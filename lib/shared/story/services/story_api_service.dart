// lib/app/services/services/story/story_api_service.dart
// تنها راه ارتباطی فلاتر با `api/v1/stories/`.
//
// دو نکته که عمداً رعایت شده‌اند:
// - قلمرو (`center_id`/`region_id`) فقط در query param می‌رود و فقط برای مسیرهای
//   ادمین؛ سرور هرگز هویت را از بدنهٔ کلاینت نمی‌خواند، پس این‌جا هم هیچ
//   `user_id`/`customer_id`/`role_id`ای ارسال نمی‌شود.
// - خطاها همان `CommerceApiException` با `code` ماشین‌خوان هستند؛ تداخل نسخهٔ
//   قفل خوش‌بینانه (۴۰۹) از `details.server_version` خوانده می‌شود.

import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

/// قلمرو درخواست ادمین — همان چیزی که `CenterProvider` نگه می‌دارد.
class StoryScope {
  final int? centerId;
  final int? regionId;

  const StoryScope({this.centerId, this.regionId});

  static const StoryScope none = StoryScope();

  Map<String, dynamic> get query => {
    'center_id': ?centerId,
    'region_id': ?regionId,
  };
}

/// پارامترهای فیلتر فهرست استوری‌ها (همان کلیدهایی که بک‌اند می‌شناسد).
class StoryListFilter {
  final String? status;
  final String? audienceType;
  final String? scope;
  final bool? isFeatured;
  final bool? isActive;
  final int? sourceTemplateId;
  final int? roleTargetId;
  final String? search;
  final int? page;
  final int? pageSize;

  const StoryListFilter({
    this.status,
    this.audienceType,
    this.scope,
    this.isFeatured,
    this.isActive,
    this.sourceTemplateId,
    this.roleTargetId,
    this.search,
    this.page,
    this.pageSize,
  });

  Map<String, dynamic> get query => {
    if (status != null) 'status': status,
    if (audienceType != null) 'audience_type': audienceType,
    if (scope != null) 'scope': scope,
    if (isFeatured != null) 'is_featured': isFeatured,
    if (isActive != null) 'is_active': isActive,
    if (sourceTemplateId != null) 'source_template_id': sourceTemplateId,
    if (roleTargetId != null) 'role_target_id': roleTargetId,
    if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
    if (page != null) 'page': page,
    if (pageSize != null) 'page_size': pageSize,
  };
}

class StoryApiService extends CommerceBaseService {
  static const String _base = 'api/v1/stories/';

  // -------------------------------------------------------------------------
  //  بیننده
  // -------------------------------------------------------------------------

  Future<StoryFeedPage> feed(StoryScope scope) async {
    try {
      final r = await dio.get('${_base}feed/', queryParameters: scope.query);
      return StoryFeedPage.fromJson(_json(_dict(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryViewer> story(int storyId, StoryScope scope) async {
    try {
      final r = await dio.get('$_base$storyId/', queryParameters: scope.query);
      return StoryViewer.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryResumePoint> resume(int storyId, StoryScope scope) async {
    try {
      final r = await dio.get(
        '$_base$storyId/resume/',
        queryParameters: scope.query,
      );
      return StoryResumePoint.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryProgressReport> recordItemView(
    int storyId,
    int itemId, {
    int watchDurationMs = 0,
    bool completed = false,
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '$_base$storyId/items/$itemId/view/',
        data: {'watch_duration_ms': watchDurationMs, 'completed': completed},
        queryParameters: scope.query,
      );
      return StoryProgressReport.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryProgressReport> markSeen(
    int storyId, {
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '$_base$storyId/seen/',
        queryParameters: scope.query,
      );
      return StoryProgressReport.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryRespondResult> respond(
    int storyId,
    int itemId, {
    required String elementId,
    required String optionId,
    required String kind,
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '$_base$storyId/items/$itemId/respond/',
        data: {'element_id': elementId, 'option_id': optionId, 'kind': kind},
        queryParameters: scope.query,
      );
      return StoryRespondResult.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryReactionResult> react(
    int storyId,
    int itemId, {
    required String reactionType,
    String elementId = '',
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '$_base$storyId/items/$itemId/react/',
        data: {'reaction_type': reactionType, 'element_id': elementId},
        queryParameters: scope.query,
      );
      return StoryReactionResult.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryReactionTally> clearReaction(
    int storyId,
    int itemId, {
    String elementId = '',
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.delete(
        '$_base$storyId/items/$itemId/react/',
        queryParameters: {'element_id': elementId, ...scope.query},
      );
      return StoryReactionTally.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryCtaClickResult> clickCta(
    int storyId,
    int itemId, {
    String elementId = '',
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '$_base$storyId/items/$itemId/cta/',
        data: {'element_id': elementId},
        queryParameters: scope.query,
      );
      return StoryCtaClickResult.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  // -------------------------------------------------------------------------
  //  ادمین: واژگان و چرخهٔ حیات
  // -------------------------------------------------------------------------

  Future<StoryMeta> meta(StoryScope scope) async {
    try {
      final r = await dio.get('${_base}meta/', queryParameters: scope.query);
      return StoryMeta.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<StoryAdminRow>> listStories(
    StoryScope scope, {
    StoryListFilter filter = const StoryListFilter(),
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/stories/',
        queryParameters: {...scope.query, ...filter.query},
      );
      return Paged.fromJson<StoryAdminRow>(r.data, StoryAdminRow.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> storyDetail(int storyId, StoryScope scope) async {
    try {
      final r = await dio.get(
        '${_base}admin/stories/$storyId/',
        queryParameters: scope.query,
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> createStory(
    Map<String, dynamic> payload,
    StoryScope scope,
  ) async {
    try {
      // ایجاد فقط INSERT سبک است؛ تایم‌اوت بالاتر برای وقتی workerها شلوغ‌اند
      final r = await dio.post(
        '${_base}admin/stories/',
        data: payload,
        queryParameters: scope.query,
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> updateStory(
    int storyId,
    Map<String, dynamic> payload,
    StoryScope scope, {
    bool patch = false,
  }) async {
    try {
      final url = '${_base}admin/stories/$storyId/';
      final r = patch
          ? await dio.patch(url, data: payload, queryParameters: scope.query)
          : await dio.put(url, data: payload, queryParameters: scope.query);
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deleteStory(int storyId, StoryScope scope) async {
    try {
      await dio.delete(
        '${_base}admin/stories/$storyId/',
        queryParameters: scope.query,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryPublishCheck> publishCheck(int storyId, StoryScope scope) async {
    try {
      final r = await dio.get(
        '${_base}admin/stories/$storyId/publish-check/',
        queryParameters: scope.query,
      );
      return StoryPublishCheck.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> publish(
    int storyId,
    StoryScope scope, {
    int? version,
  }) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/publish/',
        data: {'version': ?version},
        queryParameters: scope.query,
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> schedule(
    int storyId,
    StoryScope scope, {
    required DateTime startsAt,
    DateTime? endsAt,
    int? version,
  }) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/schedule/',
        data: {
          'starts_at': startsAt.toUtc().toIso8601String(),
          if (endsAt != null) 'ends_at': endsAt.toUtc().toIso8601String(),
          'version': ?version,
        },
        queryParameters: scope.query,
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> unpublish(int storyId, StoryScope scope) async {
    return _transition(storyId, scope, 'unpublish');
  }

  Future<StoryAdminRow> archive(int storyId, StoryScope scope) async {
    return _transition(storyId, scope, 'archive');
  }

  Future<StoryAdminRow> duplicate(int storyId, StoryScope scope) async {
    return _transition(storyId, scope, 'duplicate');
  }

  Future<StoryAdminRow> applyTemplate(
    int storyId,
    int templateId,
    StoryScope scope,
  ) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/apply-template/',
        data: {'template_id': templateId},
        queryParameters: scope.query,
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAdminRow> _transition(
    int storyId,
    StoryScope scope,
    String action,
  ) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/$action/',
        data: const {},
        queryParameters: scope.query,
      );
      return StoryAdminRow.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  // -------------------------------------------------------------------------
  //  ادمین: اسلایدها
  // -------------------------------------------------------------------------

  Future<List<StoryItemAdmin>> listItems(int storyId, StoryScope scope) async {
    try {
      final r = await dio.get(
        '${_base}admin/stories/$storyId/items/',
        queryParameters: scope.query,
      );
      return StoryItemAdmin.listFrom(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryItemAdmin> saveItem(
    int storyId,
    Map<String, dynamic> payload,
    StoryScope scope,
  ) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/items/',
        data: payload,
        queryParameters: scope.query,
      );
      return StoryItemAdmin.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<List<StoryItemAdmin>> reorderItems(
    int storyId,
    List<int> itemIds,
    StoryScope scope,
  ) async {
    try {
      final r = await dio.post(
        '${_base}admin/stories/$storyId/items/reorder/',
        data: {'item_ids': itemIds},
        queryParameters: scope.query,
      );
      return StoryItemAdmin.listFrom(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deleteItem(int storyId, int itemId, StoryScope scope) async {
    try {
      await dio.delete(
        '${_base}admin/stories/$storyId/items/$itemId/',
        queryParameters: scope.query,
      );
    } catch (e) {
      fail(e);
    }
  }

  /// آپلود رسانهٔ اسلاید. `onProgress` و `cancelToken` برای نوار پیشرفت و
  /// لغو/تلاش دوبارهٔ ادیتورند (تنها جایی که در این پروژه لازم شد).
  ///
  /// تایم‌اوت جدا از ApiClient عمومی است تا آپلود ویدیوی حجیم به‌اشتباه
  /// Timeout نشود؛ پیشرفت واقعی از `onSendProgress` می‌آید.
  Future<UploadedStoryAsset> uploadAsset(
    int storyId, {
    required String mediaType,
    String? filePath,
    Uint8List? bytes,
    String filename = 'media',
    int? itemId,
    int? declaredDurationMs,
    StoryScope scope = StoryScope.none,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (filePath == null && bytes == null) {
      throw ArgumentError('یا filePath یا bytes لازم است.');
    }
    try {
      final safeName = _uploadBasename(filename, filePath);
      final file = filePath != null
          ? await MultipartFile.fromFile(filePath, filename: safeName)
          : MultipartFile.fromBytes(bytes!, filename: safeName);
      final r = await dio.post(
        '${_base}admin/stories/$storyId/uploads/',
        data: FormData.fromMap({
          'file': file,
          'media_type': mediaType,
          'item_id': ?itemId,
          'declared_duration_ms': ?declaredDurationMs,
        }),
        queryParameters: scope.query,
        options: Options(
          // ارسال فایل حجیم ممکن است چند دقیقه طول بکشد.
          sendTimeout: const Duration(minutes: 15),
          receiveTimeout: const Duration(minutes: 5),
        ),
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      );
      return UploadedStoryAsset.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  /// نام فایل برای multipart — روی ویندوز `\` را هم می‌فهمد.
  static String _uploadBasename(String filename, String? filePath) {
    final fromName = filename.trim();
    if (fromName.isNotEmpty &&
        !fromName.contains('/') &&
        !fromName.contains('\\')) {
      return fromName;
    }
    final raw = (filePath ?? fromName).trim();
    if (raw.isEmpty) return 'media';
    final parts = raw.replaceAll('\\', '/').split('/');
    final base = parts.isEmpty ? 'media' : parts.last.trim();
    return base.isEmpty ? 'media' : base;
  }

  // -------------------------------------------------------------------------
  //  ادمین: قالب‌ها
  // -------------------------------------------------------------------------

  Future<List<StoryTemplate>> listTemplates(
    StoryScope scope, {
    String? category,
    int? templateId,
    String? search,
    int? page,
    int? pageSize,
  }) async => (await listTemplatesPage(
    scope,
    category: category,
    templateId: templateId,
    search: search,
    page: page,
    pageSize: pageSize,
  )).results;

  /// همان فهرست با صفحه‌بندی — صفحهٔ ادمین به `count` و `pages` نیاز دارد.
  Future<Paged<StoryTemplate>> listTemplatesPage(
    StoryScope scope, {
    String? category,
    int? templateId,
    String? search,
    int? page,
    int? pageSize,
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/templates/',
        queryParameters: {
          ...scope.query,
          'category': ?category,
          'template_id': ?templateId,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          'page': ?page,
          'page_size': ?pageSize,
        },
      );
      return Paged.fromJson<StoryTemplate>(r.data, StoryTemplate.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryTemplate> templateDetail(int templateId, StoryScope scope) async {
    try {
      final r = await dio.get(
        '${_base}admin/templates/$templateId/',
        queryParameters: scope.query,
      );
      return StoryTemplate.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deleteTemplate(int templateId, StoryScope scope) async {
    try {
      await dio.delete(
        '${_base}admin/templates/$templateId/',
        queryParameters: scope.query,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryTemplate> createTemplate(
    Map<String, dynamic> payload,
    StoryScope scope,
  ) async {
    try {
      final r = await dio.post(
        '${_base}admin/templates/',
        data: payload,
        queryParameters: scope.query,
      );
      return StoryTemplate.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryTemplate> updateTemplate(
    int templateId,
    Map<String, dynamic> payload,
    StoryScope scope,
  ) async {
    try {
      final r = await dio.patch(
        '${_base}admin/templates/$templateId/',
        data: payload,
        queryParameters: scope.query,
      );
      return StoryTemplate.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  /// آپلود تصویر پیش‌نمایش/پس‌زمینهٔ قالب — فقط همان یک کلید ارسال می‌شود تا
  /// مقادیر دیگر قالب دست‌نخورده بمانند.
  Future<StoryTemplate> uploadTemplateImage(
    int templateId, {
    required String field,
    String? filePath,
    Uint8List? bytes,
    String filename = 'image.jpg',
    StoryScope scope = StoryScope.none,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (field != 'preview_image' && field != 'background_image') {
      throw ArgumentError('field باید preview_image یا background_image باشد.');
    }
    try {
      final file = filePath != null
          ? await MultipartFile.fromFile(
              filePath,
              filename: filePath.split('/').last,
            )
          : MultipartFile.fromBytes(bytes!, filename: filename);
      final r = await dio.patch(
        '${_base}admin/templates/$templateId/',
        data: FormData.fromMap({field: file}),
        queryParameters: scope.query,
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      );
      return StoryTemplate.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  /// «ذخیره به‌عنوان قالب» — یک اسلاید آماده به کتابخانهٔ قالب‌ها اضافه می‌شود.
  Future<StoryTemplate> templateFromStory(
    int itemId, {
    String? title,
    String? description,
    String category = 'GENERAL',
    StoryScope scope = StoryScope.none,
  }) async {
    try {
      final r = await dio.post(
        '${_base}admin/templates/from-story/',
        data: {
          'item_id': itemId,
          'title': ?title,
          'description': ?description,
          'category': category,
        },
        queryParameters: scope.query,
      );
      return StoryTemplate.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  // -------------------------------------------------------------------------
  //  ادمین: تحلیل
  // -------------------------------------------------------------------------

  Future<StoryAnalyticsOverview> overview({
    StoryScope scope = StoryScope.none,
    int? days,
    int limit = 10,
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/analytics/overview/',
        queryParameters: {...scope.query, 'days': ?days, 'limit': limit},
      );
      return StoryAnalyticsOverview.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<List<StoryAnalyticsRow>> analyticsRollup({
    StoryScope scope = StoryScope.none,
    int? days,
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/analytics/stories/',
        queryParameters: {...scope.query, 'days': ?days},
      );
      return StoryAnalyticsRow.listFrom(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryAnalyticsDetail> storyAnalytics(
    int storyId, {
    StoryScope scope = StoryScope.none,
    int? days,
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/analytics/stories/$storyId/',
        queryParameters: {...scope.query, 'days': ?days},
      );
      return StoryAnalyticsDetail.fromJson(_json(unwrap(r)));
    } catch (e) {
      fail(e);
    }
  }

  Future<StoryViewerList> storyViewers(
    int storyId, {
    StoryScope scope = StoryScope.none,
    bool unseen = false,
    int limit = 50,
  }) async {
    try {
      final r = await dio.get(
        '${_base}admin/analytics/stories/$storyId/viewers/',
        queryParameters: {
          ...scope.query,
          'mode': unseen ? 'unseen' : 'seen',
          'limit': limit,
        },
      );
      return StoryViewerList.fromJson(_json(_dict(r)));
    } catch (e) {
      fail(e);
    }
  }
}

/// نسخهٔ سرور از یک استثنای تداخل قفل (۴۰۹)؛ `null` یعنی خطای دیگری بود.
int? storyServerVersion(Object error) {
  if (error is! CommerceApiException ||
      error.code != 'STORY_VERSION_CONFLICT') {
    return null;
  }
  final raw = error.details['server_version'];
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString() ?? '');
}

Map<String, dynamic> _json(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// بدنهٔ دیکشنریِ پاسخ، پیش از آنکه `unwrap` آن را به «results» تقلیل دهد.
/// `ResponseHelper.getRawData` هر نگاشتهٔ دارای «results» را به خود فهرست
/// تبدیل می‌کند، پس شمارهای کنارش (`count`/`total_pages`/`unseen_count`/
/// `audience_size`) تنها با این خوانش به مدل می‌رسند.
Object? _dict(Response r) {
  final data = r.data;
  if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
    return data['data'];
  }
  return data;
}
