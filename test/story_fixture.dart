// test/story_fixture.dart
//
// سرور ساختگیِ /api/v1/stories/ برای تست‌های قرارداد استوری.
//
// بدنه‌ها عین قراردادهای `stories/api`‌اند (پوشش {success,status_code,message,
// data,errors}، سطر `story_row`، واژگان `meta_payload` و کلیدهای `editor_state`)
// تا هیچ تستی قرارداد را دوباره و به‌شکل دلخواه ننویسد.
//
// مسیرها «کلید»ند، نه قطعهٔ متنی: `method + مسیرِ خالص‌شده` با عدد جای‌نگهداشته
// (':id'). دلیلش این است که `admin/stories/` پیش‌وند `admin/stories/12/` است و
// با تطبیق «شامل‌شدن» پاسخِ اشتباه به درخواستِ اشتباه می‌چسبد.
//
// سرویس استوری dio تزریقی نمی‌گیرد (dio از `ApiClient` می‌آید)، پس `install()`
// همان adapter را عوض می‌کند.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

const String kStoryBase = 'api/v1/stories/';

/// یک پاسخ برنامه‌ریزی‌شده: یا دادهٔ موفق، یا خطای سرور با کد ماشین‌خوان.
///
/// `delay` آن endpoint را روی سیم نگه می‌دارد تا تستِ ترتیبِ درخواست‌ها
/// (مثلاً «ذخیره باید پیش از انتشار تمام شود») به میکروتسکِ dio وابسته نماند.
class Stub {
  const Stub(
    this.data, {
    this.message = 'موفق',
    this.delay,
    this.echoKeys = const [],
  }) : status = 200,
       code = 'OK',
       details = const {};

  const Stub.error(
    this.message, {
    this.status = 400,
    this.code = 'REQUEST_FAILED',
    this.details = const {},
    this.delay,
    this.echoKeys = const [],
  }) : data = null;

  final Object? data;
  final String message;
  final int status;
  final String code;
  final Map<String, dynamic> details;
  final Duration? delay;

  /// کلیدهایی که پاسخ از بدنهٔ درخواست برداشته می‌شود. سرور واقعی همان چیزی
  /// را که ذخیره کرده برمی‌گرداند؛ ادیتور هم پاسخِ نوشتن را می‌بلعد
  /// (`_absorbSlide`)، پس بی‌این بازگشتِ عددِ ساختگیِ ثابتِ فیک، وضعیتِ محلی
  /// را خراب می‌کند (مثلاً `media_start_ms` پنجره‌های ویدیو صفر می‌شود).
  final List<String> echoKeys;
}

/// `GET admin/stories/:id/publish/` → `GET admin/stories/:id/publish/` با ':id'.
String storyRouteKey(RequestOptions o) {
  var path = o.path;
  if (path.startsWith(kStoryBase)) path = path.substring(kStoryBase.length);
  final segments = path
      .split('/')
      .map((s) => RegExp(r'^\d+$').hasMatch(s) ? ':id' : s)
      .join('/');
  return '${o.method} $segments';
}

class StoryFakeApi {
  final Map<String, Stub> routes = <String, Stub>{};
  final List<RequestOptions> calls = <RequestOptions>[];

  /// adapter مشترک همهٔ سرویس‌ها را به همین سرور وصل می‌کند.
  void install() {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient().dio.httpClientAdapter = _Adapter(this);
    // نوار تعامل Viewer لایک را صدا می‌زند؛ بدون پاسخ، Timerِ dio ته تست می‌ماند.
    final likeStub = Stub({'liked': false, 'likes_count': 0, 'count': 0});
    routes['GET api/v1/comments/likes/'] = likeStub;
    routes['GET /api/v1/comments/likes/'] = likeStub;
  }

  /// آخرین mount برنده است — تست می‌تواند میانِ جریان پاسخ را عوض کند.
  void mount(String key, Stub stub) => routes[key] = stub;

  void clearCalls() => calls.clear();

  List<RequestOptions> to(String key) =>
      calls.where((c) => storyRouteKey(c) == key).toList(growable: false);

  RequestOptions call(String key) {
    final found = to(key);
    if (found.isEmpty) {
      throw StateError(
        'درخواستی با کلید «$key» ثبت نشد؛ ثبت‌شده‌ها: '
        '${calls.map(storyRouteKey).toList()}',
      );
    }
    return found.last;
  }

  /// کلیدهای بدنه (JSON یا FormData) + query یک درخواست.
  Set<String> sentKeys(RequestOptions o) => {
    ...o.queryParameters.keys,
    ...bodyOf(o).keys,
  };

  Map<String, dynamic> bodyOf(RequestOptions o) {
    final data = o.data;
    if (data is FormData) {
      return {
        for (final e in data.fields) e.key: e.value,
        for (final e in data.files) e.key: e.value,
      };
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    final raw = o.extra['raw_body'];
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  Future<ResponseBody> handle(
    RequestOptions o, [
    Stream<Uint8List>? requestStream,
  ]) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      o.extra['raw_body'] = utf8.decode(bytes, allowMalformed: true);
    }
    calls.add(o);
    final key = storyRouteKey(o);
    final stub = routes[key];
    if (stub == null) {
      return _body({
        'success': false,
        'status_code': 500,
        'message': 'پاسخی برای «$key» برنامه‌ریزی نشده بود',
        'errors': {'code': 'UNROUTED', 'route': key},
      }, 500);
    }
    if (stub.delay != null) {
      await Future<void>.delayed(stub.delay!);
    }
    if (stub.status != 200) {
      return _body({
        'success': false,
        'status_code': stub.status,
        'message': stub.message,
        'code': stub.code,
        'data': null,
        // `CommerceApiException.from` کد و details را از همین‌جا می‌خواند.
        'errors': {'code': stub.code, ...stub.details},
      }, stub.status);
    }
    return _body({
      'success': true,
      'status_code': stub.status,
      'message': stub.message,
      'data': _echoed(stub, o),
    }, stub.status);
  }

  /// `echoKeys` = «سرور همان مقادیرِ درخواست را ذخیره کرد».
  Object? _echoed(Stub stub, RequestOptions o) {
    final data = stub.data;
    if (stub.echoKeys.isEmpty || data is! Map<String, dynamic>) return data;
    final sent = bodyOf(o);
    return {
      ...data,
      for (final key in stub.echoKeys)
        if (sent.containsKey(key)) key: sent[key],
    };
  }

  ResponseBody _body(Object? json, int status) => ResponseBody.fromString(
    jsonEncode(json),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.api);

  final StoryFakeApi api;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => api.handle(options, requestStream);
}

// ============================================================ واژگان (meta/)

/// عین `serializers.meta_payload` — مقادیر و برچسب‌ها از خود enumها.
Map<String, dynamic> metaPayload({
  int canvasWidth = 1080,
  int canvasHeight = 1920,
  int maxItems = 20,
  int maxLayers = 12,
  int defaultDurationMs = 5000,
  bool canView = true,
  bool canAdd = true,
  bool canEdit = true,
  bool canDelete = true,
  bool canAnalytics = true,
}) => {
  'schema_version': 1,
  'canvas': {'width': canvasWidth, 'height': canvasHeight, 'aspect': '9:16'},
  'limits': {
    'max_items': maxItems,
    'max_layers': maxLayers,
    'default_duration_ms': defaultDurationMs,
    'max_image_upload_bytes': 8388608,
    'max_video_upload_bytes': 67108864,
    'min_image_edge': 240,
    // آینهٔ `stories/constants.py`: برشِ ۳۰ ثانیه‌ای، سقفِ ۵ دقیقهٔ هر فایل
    // و بودجهٔ ۳۰ مگابایتیِ کل فایل‌های یک استوری.
    'video_part_ms': 30000,
    'max_video_duration_ms': 300000,
    'max_story_media_bytes': 31457280,
  },
  'statuses': [
    {'value': 'DRAFT', 'label': 'پیش‌نویس'},
    {'value': 'SCHEDULED', 'label': 'زمان‌بندی‌شده'},
    {'value': 'PUBLISHED', 'label': 'منتشرشده'},
    {'value': 'EXPIRED', 'label': 'منقضی'},
    {'value': 'ARCHIVED', 'label': 'بایگانی‌شده'},
  ],
  'scopes': [
    {'value': 'CENTER', 'label': 'مرکز'},
    {'value': 'REGION', 'label': 'موسسه'},
    {'value': 'GLOBAL', 'label': 'سراسری'},
  ],
  'audience_types': [
    {'value': 'ALL', 'label': 'همه'},
    {'value': 'CUSTOMERS', 'label': 'متقاضیان'},
    {'value': 'STAFF', 'label': 'کادر سازمان'},
  ],
  'audience_rules': [
    {
      'key': 'gender',
      'label': 'جنسیت',
      'kind': 'choice',
      'options': [
        {'value': 'female', 'label': 'دختر'},
        {'value': 'male', 'label': 'پسر'},
      ],
      'help_text': '',
    },
  ],
  'item_types': [
    {'value': 'IMAGE', 'label': 'تصویر'},
    {'value': 'VIDEO', 'label': 'ویدیو'},
    {'value': 'TEXT', 'label': 'متن'},
  ],
  'layer_types': [
    {'value': 'TEXT', 'label': 'متن'},
    {'value': 'IMAGE', 'label': 'تصویر'},
    {'value': 'SHAPE', 'label': 'شکل'},
    {'value': 'POLL', 'label': 'نظرسنجی'},
  ],
  'transitions': [
    {'value': 'NONE', 'label': 'بدون انتقال'},
    {'value': 'FADE', 'label': 'محو'},
    {'value': 'SLIDE', 'label': 'لغزش'},
    {'value': 'ZOOM', 'label': 'بزرگ‌نمایی'},
  ],
  'reactions': [
    {'value': 'HEART', 'label': '❤️ علاقه‌مند'},
    {'value': 'LIKE', 'label': '👍 پسند'},
  ],
  'interaction_kinds': [
    {'value': 'POLL', 'label': 'نظرسنجی'},
    {'value': 'QUIZ', 'label': 'آزمون'},
  ],
  'template_categories': [
    {'value': 'ANNOUNCE', 'label': 'اطلاع‌رسانی'},
    {'value': 'OFFER', 'label': 'پیشنهاد و تخفیف'},
  ],
  'cta_targets': [
    {'value': 'NONE', 'label': 'بدون', 'needs_id': false},
    {'value': 'COURSE', 'label': 'دوره', 'needs_id': true},
  ],
  'capabilities': {
    'story': {
      'view': canView,
      'add': canAdd,
      'edit': canEdit,
      'delete': canDelete,
      'publish': canEdit,
      'archive': canEdit,
    },
    'analytics': {'view': canAnalytics},
    'template': {
      'view': canView,
      'add': canAdd,
      'edit': canEdit,
      'delete': canDelete,
    },
  },
};

// ============================================================ سطرها

/// `serializers.story_row`.
Map<String, dynamic> storyRow({
  int id = 12,
  String title = 'استوری سرور',
  String status = 'DRAFT',
  String statusLabel = 'پیش‌نویس',
  String effectiveStatus = 'DRAFT',
  int version = 7,
  int centerId = 4,
  int regionId = -1,
  String scope = 'CENTER',
  String audienceType = 'ALL',
  Map<String, dynamic> audienceRules = const {'gender': 'female'},
  List<int> roleTargetIds = const [],
  int? sourceTemplateId,
  int? itemCount,
  bool isActive = true,
  bool isFeatured = false,
  DateTime? startsAt,
  DateTime? endsAt,
}) => {
  'id': id,
  'title': title,
  'description': 'توضیح سرور',
  'cover_url': null,
  'status': status,
  'status_label': statusLabel,
  'effective_status': effectiveStatus,
  'effective_status_label': statusLabel,
  'audience_type': audienceType,
  'audience_label': 'همه',
  'audience_rules': audienceRules,
  'role_target_ids': roleTargetIds,
  'scope': scope,
  'center_id': centerId,
  'region_id': regionId,
  'priority': 2,
  'sort_order': 9,
  'is_featured': isFeatured,
  'is_active': isActive,
  'starts_at': startsAt?.toUtc().toIso8601String(),
  'ends_at': endsAt?.toUtc().toIso8601String(),
  'reactions_enabled': true,
  'source_template_id': sourceTemplateId,
  'version': version,
  'created_at': null,
  'updated_at': null,
  'item_count': itemCount,
};

/// سند `editor_state` خالی — همان شکلی که سرور در `item_row` می‌گذارد.
Map<String, dynamic> slideDoc({List<Map<String, dynamic>> layers = const []}) =>
    {
      'schema_version': 1,
      'canvas': {
        'width': 1080,
        'height': 1920,
        'background': {'type': 'color', 'color': '#101010'},
      },
      'layers': layers,
    };

/// `serializers.feed_entry_payload` — یک حلقهٔ نوار استوری.
Map<String, dynamic> feedEntry({
  int storyId = 12,
  String title = 'استوری خوراک',
  String? coverUrl,
  int itemCount = 3,
  bool isSeen = false,
  bool isFeatured = false,
  int? resumeItemId,
  DateTime? endsAt,
  bool reactionsEnabled = true,
}) => {
  'story_id': storyId,
  'title': title,
  'cover_url': coverUrl,
  'item_count': itemCount,
  'is_seen': isSeen,
  'is_featured': isFeatured,
  'resume_item_id': resumeItemId,
  'ends_at': endsAt?.toUtc().toIso8601String(),
  'reactions_enabled': reactionsEnabled,
};

/// `serializers.item_row`.
Map<String, dynamic> itemRow({
  int id = 90,
  int storyId = 12,
  int storyVersion = 7,
  String itemType = 'TEXT',
  int order = 1,
  int duration = 5000,
  int mediaStartMs = 0,
  Map<String, dynamic>? editorState,
  Map<String, dynamic> cta = const {},
  List<String> pendingUploads = const [],
}) => {
  'id': id,
  'story_id': storyId,
  'story_version': storyVersion,
  'item_type': itemType,
  'order': order,
  'duration': duration,
  'media_start_ms': mediaStartMs,
  'transition': 'NONE',
  'is_active': true,
  'source_image_url': null,
  'source_video_url': null,
  'thumbnail_url': null,
  'rendered_media_url': null,
  'media_meta': const {},
  'editor_state': editorState ?? slideDoc(),
  'asset_refs': const [],
  'pending_uploads': pendingUploads,
  'cta': cta,
  'created_at': null,
  'updated_at': null,
};

/// `serializers.template_row`.
Map<String, dynamic> templateRow({
  int id = 5,
  String title = 'قالب سرور',
  String category = 'ANNOUNCE',
  int storyCount = 3,
  bool isActive = true,
  bool isFeatured = false,
}) => {
  'id': id,
  'title': title,
  'description': 'توضیح قالب',
  'preview_url': 'https://cdn.test/preview.png',
  'background_url': null,
  'editor_state': slideDoc(),
  'category': category,
  'category_label': 'اطلاع‌رسانی',
  'is_active': isActive,
  'is_featured': isFeatured,
  'sort_order': 4,
  'scope': 'CENTER',
  'center_id': 4,
  'region_id': -1,
  'story_count': storyCount,
  'updated_at': null,
};

/// `paginated_response` — صفحه‌بندی دستی پروژه.
Map<String, dynamic> paged(
  List<Map<String, dynamic>> results, {
  int count = 1,
  int totalPages = 1,
  int currentPage = 1,
  bool hasNext = false,
  bool hasPrevious = false,
}) => {
  'results': results,
  'count': count,
  'total_pages': totalPages,
  'current_page': currentPage,
  'has_next': hasNext,
  'has_previous': hasPrevious,
};

/// پاسخ `/uploads/`.
Map<String, dynamic> uploadPayload({
  String assetId = 'as-1',
  String url = 'https://cdn.test/media/full.png',
  String thumbnailUrl = 'https://cdn.test/media/thumb.png',
  String mediaType = 'image',
}) => {
  'asset_id': assetId,
  'url': url,
  'thumbnail_url': thumbnailUrl,
  'media_type': mediaType,
  'meta': {'width': 1080, 'height': 1920},
};

/// پاسخ `publish-check/`.
Map<String, dynamic> publishCheckPayload({
  bool publishable = false,
  List<String> blockers = const ['اسلاید بدون رسانهٔ معتبر'],
  int storyId = 12,
  String status = 'DRAFT',
}) => {
  'story_id': storyId,
  'status': status,
  'effective_status': status,
  'publishable': publishable,
  'blockers': blockers,
};
