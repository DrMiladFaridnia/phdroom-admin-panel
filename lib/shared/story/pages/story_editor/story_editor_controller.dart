// lib/app/pages/story_editor/story_editor_controller.dart
//
// تنها پیاده‌سازیِ «سند ادیتور استوری» در پروژه. چیدمان دسکتاپ (سه پنل) و
// چیدمان موبایل (شیت‌ها) فقط دو نمای همین یک کنترل‌کننده‌اند؛ هیچ‌کدام
// اسلاید، لایه، تاریخچه، آپلود یا ذخیرهٔ خودکار را دوباره نمی‌سازد.
//
// قوانینی که این فایل نگه می‌دارد:
// ۱) سند ادیتور همان `editor_state` سرور است: لایه‌ها روی همان کلیدهای مجاز
//    نوشته می‌شوند و هیچ قلم اختراعی به `/items/` نمی‌رود.
// ۲) هر واژه، هر حد و هر مقصد از `meta/` می‌آید؛ ادیتور چیزی را ترجمه یا حدس
//    نمی‌زند (انتخاب، نه تایپ).
// ۳) رسانه تنها با آپلودِ سرور معتبر می‌شود: `asset_id` و `src` از پاسخ آپلود
//    برمی‌دارند و هیچ مسیری محلی ساخته نمی‌شود. لایهٔ تصویر/استیکر و اشارهٔ
//   «منشن» پیش از داشتنِ منبع اصلاً ساخته نمی‌شوند.
// ۴) قفل خوش‌بینانه: هر نوشتن `version` سرور را می‌برد و در ۴۰۹ پیام
//    «نسخهٔ تازه‌تر روی سرور است» نشان داده می‌شود؛ سند محلی نمی‌سوزد.

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';

/// حالت نوار ذخیره — همان چیزی که هر دو چیدمان نشان می‌دهند.
enum StorySaveStatus { loading, saved, unsaved, saving, failed }

/// مقصدِ فایلِ آپلودشده داخل سند.
enum StoryUploadTarget {
  /// رسانهٔ تمام‌صفحهٔ اسلاید. ویدیو فقط از این مسیر می‌آید.
  slideMedia,

  /// پس‌زمینهٔ بوم (`canvas.background` با نوع image).
  background,

  /// یک لایهٔ تصویر/استیکر تازه روی اسلاید.
  layerImage,
}

/// پیشرفت یک آپلود — نوار پیشرفت، لغو و تلاش دوباره از همین شیء می‌خوانند.
class StoryUploadTask {
  StoryUploadTask({
    required this.slide,
    required this.mediaType,
    required this.target,
    required this.filename,
  });

  final StorySlideDraft slide;
  final String mediaType;
  final StoryUploadTarget target;
  final String filename;

  /// فقط برای `StoryUploadTarget.layerImage`: اگر ست باشد، فایل جدید جای
  /// منبعِ همین لایه می‌نشیند به‌جای آنکه لایهٔ تازه‌ای بسازد.
  String? replaceLayerId;
  final CancelToken cancelToken = CancelToken();

  String? filePath;
  Uint8List? bytes;
  double fraction = 0;
  String? error;
  bool finished = false;

  bool get isPending => error == null && !finished;

  bool get isFailed => error != null;
}

/// یک اسلاید در حال ویرایش — دقیقاً همان بارِ نوشتنیِ `/items/`.
class StorySlideDraft {
  StorySlideDraft({
    this.id,
    required this.itemType,
    required this.durationMs,
    required this.transition,
    required this.doc,
    this.isActive = true,
    this.cta = const StoryCtaDraft(),
    this.imageUrl,
    this.videoUrl,
    this.thumbnailUrl,
    this.imageAssetId,
    this.videoAssetId,
    this.mediaMeta = const {},
    this.mediaStartMs = 0,
    List<String> pendingUploads = const [],
  }) : pendingUploads = List.of(pendingUploads);

  factory StorySlideDraft.fromRow(StoryItemAdmin row) => StorySlideDraft(
    id: row.id,
    itemType: row.itemType,
    durationMs: row.durationMs,
    transition: row.transition,
    isActive: row.isActive,
    doc: deepCloneMap(row.doc.raw),
    cta: row.cta,
    imageUrl: row.sourceImageUrl,
    videoUrl: row.sourceVideoUrl,
    thumbnailUrl: row.thumbnailUrl,
    mediaMeta: deepCloneMap(row.mediaMeta),
    mediaStartMs: row.mediaStartMs,
    pendingUploads: row.pendingUploads,
  );

  /// تا سرور پاسخ ندهد `null` می‌ماند؛ «تازهٔ ذخیره‌نشده» از «ویرایش‌شده»
  /// همین‌جا جدا می‌شود.
  int? id;
  String itemType;
  int durationMs;
  String transition;
  bool isActive;
  StoryCtaDraft cta;

  /// سند ادیتور (`editor_state`) — نقشهٔ زنده؛ تاریخچه از همین نسخه‌برداری
  /// می‌کند، پس درونش بنویس، جایگزینش نکن.
  final Map<String, dynamic> doc;

  String? imageUrl;
  String? videoUrl;
  String? thumbnailUrl;
  Map<String, dynamic> mediaMeta;
  List<String> pendingUploads;

  /// کدِ داراییِ رسانهٔ اسلاید — تنها چیزی که سرور برای نشانه گرفتنِ فایل
  /// می‌پذیرد. بازکردنِ پیش‌نویسِ ذخیره‌شده آن را نمی‌دهد (سرور پاسخِ نوشتن را
  /// با کد نمی‌فرستد)، پس `null` یعنی «همان رسانه‌ای که روی سرور است بماند».
  String? imageAssetId;
  String? videoAssetId;

  /// پنجرهٔ این اسلاید داخل فایلِ ویدیو (میلی‌ثانیه از ابتدای فایل) — یک
  /// ویدیوی بلند یک فایل می‌ماند و هر اسلاید از همین نقطه پخش می‌شود.
  int mediaStartMs;

  bool dirty = false;
  bool orderDirty = false;

  bool get isNew => id == null;

  bool get hasMedia => imageUrl != null || videoUrl != null;

  bool get isVideo => itemType == 'VIDEO';

  /// رسانهٔ اسلاید برای موتور رندر — یک‌جا ساخته می‌شود تا بومِ ویرایش و
  /// تصویرکِ نوار اسلایدها یکی بمانند.
  StoryItemMedia get mediaView => StoryItemMedia(
    imageUrl: imageUrl,
    videoUrl: videoUrl,
    thumbnailUrl: thumbnailUrl,
    meta: mediaMeta,
    startMs: mediaStartMs,
  );

  StoryDoc get view => StoryDoc(doc);

  List<Map<String, dynamic>> get layers => _growableMaps(doc, 'layers');

  Map<String, dynamic> get canvas => _growableMap(doc, 'canvas');

  Map<String, dynamic> get background => _growableMap(canvas, 'background');

  Map<String, dynamic>? layer(String id) {
    for (final layer in layers) {
      if ('${layer['id']}' == id) return layer;
    }
    return null;
  }

  /// لایهٔ تازه همیشه جلوی همه می‌آید.
  int nextZIndex() {
    var top = 0;
    for (final layer in layers) {
      final value = layer['z_index'];
      if (value is num && value.toInt() > top) top = value.toInt();
    }
    return top + 1;
  }

  Map<String, dynamic> toWritePayload({required int order}) => {
    if (id != null) 'id': id,
    'item_type': itemType,
    'order': order,
    'duration': durationMs,
    'media_start_ms': mediaStartMs,
    'transition': transition,
    'is_active': isActive,
    'editor_state': doc,
    if (imageAssetId != null) 'source_image': imageAssetId,
    if (videoAssetId != null) 'source_video': videoAssetId,
    'cta_label': cta.label,
    'cta_target_type': cta.targetType,
    if (cta.targetId != null) 'cta_target_id': cta.targetId,
    'cta_target_value': cta.targetValue,
  };
}

Map<String, dynamic> _growableMap(Map<String, dynamic> source, String key) {
  final existing = source[key];
  if (existing is Map<String, dynamic>) return existing;
  return source[key] = <String, dynamic>{};
}

List<Map<String, dynamic>> _growableMaps(
  Map<String, dynamic> source,
  String key,
) {
  final existing = source[key];
  if (existing is List<Map<String, dynamic>>) return existing;
  final raw = existing is List ? existing : const [];
  return source[key] = raw
      .map((item) => item is Map<String, dynamic> ? item : <String, dynamic>{})
      .toList(growable: true);
}

/// نسخه‌برداری عمیق از سند — پایهٔ تاریخچهٔ بازگشت/برگشت.
Map<String, dynamic> deepCloneMap(Map<String, dynamic> source) =>
    jsonDecode(jsonEncode(source)) as Map<String, dynamic>;

/// لایه‌های بی‌منبع: سرور این‌ها را بدون فایل/هدف نمی‌پذیرد، پس ادیتور اول
/// منبع را می‌گیرد (آپلود یا انتخابگر) و بعد لایه را می‌سازد.
const Set<String> kStoryLayerNeedsSource = {'IMAGE', 'STICKER', 'MENTION'};

/// اسکلتِ معتبرِ یک لایهٔ تازه — فقط قلم‌هایی که اعتبارسنجِ سرور برایشان
/// «رشته/ساختار لازم است» را می‌گذارد؛ متن و مقصد را خودش خالی می‌گذارد تا
/// ادیتور (نه این فایل) پر کند.
Map<String, dynamic> newLayerDraft(
  String type, {
  required String id,
  required int zIndex,
  required StoryDocDefaults defaults,
}) {
  final layer = <String, dynamic>{
    'id': id,
    'type': type,
    'x': defaults.x,
    'y': defaults.y,
    'width': defaults.width,
    'height': defaults.height,
    'z_index': zIndex,
  };
  switch (type) {
    case 'TEXT':
      layer['text'] = '';
    case 'EMOJI':
      layer['char'] = '';
    case 'SHAPE':
      layer['shape'] = 'round_rect';
    case 'CTA':
    case 'LINK':
      layer['label'] = '';
      layer['target_type'] = 'NONE';
    case 'POLL':
      layer['poll'] = {
        'question': '',
        'options': [
          {'label': ''},
          {'label': ''},
        ],
      };
    case 'QUIZ':
      layer['quiz'] = {
        'question': '',
        'correct_index': 0,
        'options': [
          {'label': ''},
          {'label': ''},
        ],
      };
    case 'LOCATION':
      layer['label'] = '';
    case 'COUNTDOWN':
      layer['label'] = '';
      layer['ends_at'] = defaults.endsAtIso;
  }
  return layer;
}

/// مقادیر اولیهٔ هندسه/زمان برای لایهٔ تازه.
class StoryDocDefaults {
  const StoryDocDefaults({
    this.x = 0.1,
    this.y = 0.42,
    this.width = 0.8,
    this.height = 0.14,
    required this.endsAtIso,
  });

  final double x;
  final double y;
  final double width;
  final double height;
  final String endsAtIso;

  factory StoryDocDefaults.now({DateTime? at}) {
    final ends = (at ?? DateTime.now()).add(const Duration(hours: 24));
    return StoryDocDefaults(endsAtIso: ends.toUtc().toIso8601String());
  }
}

/// سند کاملِ لحظهٔ ویرایش (سربرگ + اسلایدها) برای تاریخچه.
class _Snapshot {
  _Snapshot(this.header, this.slidesJson, this.selected, this.selectedLayer);

  final Map<String, dynamic> header;
  final String slidesJson;
  final int selected;
  final String? selectedLayer;
}

/// کنترل‌کنندهٔ مشترک ادیتور (موبایل + دسکتاپ).
class StoryEditorController extends ChangeNotifier {
  StoryEditorController({
    required this.scope,
    this.storyId,
    this.initialTemplateId,
    StoryApiService? api,
    this.autosaveAfter = const Duration(milliseconds: 1200),
  }) : _api = api ?? StoryApiService();

  static const int _historyLimit = 60;
  // سقفِ مدتِ یک اسلاید = سقفِ مدتِ یک فایل ویدیو (`MAX_VIDEO_DURATION_SECONDS`
  // در `stories/constants.py`): یک ویدیوی بلند *یک اسلاید* می‌ماند و برشِ ۳۰
  // ثانیه‌ای در *نمایش* انجام می‌شود، پس ادیتور نباید ۱۴۳ ثانیه را ۱۲۰ کند.
  static const int _maxDurationMs = 300000;
  static const int _minDurationMs = 1000;
  static const String conflictCode = 'STORY_VERSION_CONFLICT';

  final StoryScope scope;
  final StoryApiService _api;

  /// فاصلهٔ آخرین ضربهٔ کلید تا درخواست ذخیره.
  final Duration autosaveAfter;

  /// شناسهٔ استوری روی سرور؛ تا ساخته نشود `null` می‌ماند.
  int? storyId;

  /// قالب انتخاب‌شده برای استوری تازه (یک‌بار اعمال می‌شود).
  int? initialTemplateId;

  // -- سربرگ ---------------------------------------------------------------
  String title = '';
  String description = '';
  String audienceType = '';
  Map<String, dynamic> audienceRules = <String, dynamic>{};
  List<int> roleTargetIds = <int>[];
  int priority = 0;
  int sortOrder = 0;
  bool isFeatured = false;
  bool isActive = true;
  bool reactionsEnabled = true;
  DateTime? startsAt;
  DateTime? endsAt;
  int serverVersion = 0;
  String status = 'DRAFT';
  String statusLabel = '';
  String effectiveStatus = '';
  String effectiveStatusLabel = '';
  String? coverUrl;

  /// بودجهٔ رسانهٔ استوری (از جزئیاتِ سرور): چقدر از سقفِ حجم پر شده است.
  /// صفر یعنی سرور هنوز چیزی نگفته — در این حالت ادیتور فقط سقفِ هر فایل
  /// را بررسی می‌کند و بودجه را به سرور می‌سپارد.
  int mediaBytesUsed = 0;
  int mediaBytesLimit = 0;
  int? sourceTemplateId;

  // -- سند -----------------------------------------------------------------
  final List<StorySlideDraft> slides = <StorySlideDraft>[];
  final List<StoryUploadTask> uploads = <StoryUploadTask>[];
  int selectedIndex = 0;
  String? selectedLayerId;

  StoryMeta? meta;
  StorySaveStatus saveStatus = StorySaveStatus.loading;
  String? saveError;
  String? conflictMessage;
  List<String> publishBlockers = const [];
  bool loading = true;
  bool busy = false;

  final List<_Snapshot> _undo = <_Snapshot>[];
  final List<_Snapshot> _redo = <_Snapshot>[];
  final Set<String> _headerTouched = <String>{};
  Timer? _autosave;
  Timer? _uiBurst;
  Timer? _historyBurst;

  /// تیک سبک فقط برای بوم — کشیدن لایه کل شِل ادیتور را rebuild نمی‌کند.
  final ValueNotifier<int> canvasEpoch = ValueNotifier<int>(0);

  /// تیک انتخاب لایه/اسلاید — بوم بدون گوش‌دادن به کل ChangeNotifier.
  final ValueNotifier<int> selectionTick = ValueNotifier<int>(0);

  /// پیشرفت آپلود (۰..۱) — نوار لودینگ بدون rebuild کل شِل.
  final ValueNotifier<double> uploadFraction = ValueNotifier<double>(0);

  /// تعداد آپلودهای در حال اجرا — برای نمایش/پنهان‌کردن overlay سبک.
  final ValueNotifier<int> uploadBusyCount = ValueNotifier<int>(0);

  bool _savingInProgress = false;
  Future<void> _saveQueue = Future<void>.value();

  // ---------------------------------------------------------------------------
  //  خواندنی‌ها
  // ---------------------------------------------------------------------------

  bool get canEdit => meta?.story.canEdit ?? false;

  bool get isArchived => status == 'ARCHIVED';

  bool get isReadOnly => isArchived || (meta != null && !canEdit);

  /// در حالت «افزودن اسلاید»: اسلایدهای ذخیره‌شده فقط حذف می‌شوند، نه ویرایش.
  bool lockSavedSlides = false;

  bool get canMutateCurrent {
    if (isReadOnly) return false;
    if (!lockSavedSlides) return true;
    final slide = selectedSlide;
    return slide == null || slide.id == null;
  }

  StoryLimits get limits => meta?.limits ?? const StoryLimits();

  bool get canUndo => !isReadOnly && _undo.isNotEmpty;

  bool get canRedo => !isReadOnly && _redo.isNotEmpty;

  bool get isSaving => _savingInProgress;

  StorySlideDraft? get selectedSlide =>
      (selectedIndex >= 0 && selectedIndex < slides.length)
      ? slides[selectedIndex]
      : null;

  Map<String, dynamic>? get selectedLayer {
    final slide = selectedSlide;
    final id = selectedLayerId;
    return (slide == null || id == null) ? null : slide.layer(id);
  }

  int get unsavedSlideCount =>
      slides.where((slide) => slide.dirty || slide.orderDirty).length;

  bool get hasPendingUploads =>
      slides.any((slide) => slide.pendingUploads.isNotEmpty);

  List<StoryUploadTask> get runningUploads =>
      uploads.where((task) => task.isPending).toList(growable: false);

  List<StoryUploadTask> get failedUploads =>
      uploads.where((task) => task.isFailed).toList(growable: false);

  /// متنِ حالت نوشتنِ سربرگ — برای توستِ «اول ذخیره کنید».
  String get readOnlyReason => isArchived
      ? 'استوری بایگانی‌شده قابل‌ویرایش نیست.'
      : 'اجازهٔ ویرایش این استوری را ندارید.';

  // ---------------------------------------------------------------------------
  //  بارگذاری
  // ---------------------------------------------------------------------------

  Future<void> load() async {
    loading = true;
    saveStatus = StorySaveStatus.loading;
    saveError = null;
    notifyListeners();
    try {
      meta ??= await _api.meta(scope);
      if (storyId == null) {
        audienceType = canonicalStoryAudience(
          _firstChoice(meta?.audienceTypes).isEmpty
              ? 'ALL'
              : _firstChoice(meta?.audienceTypes),
        );
        statusLabel = meta?.labelFor(meta?.statuses ?? const [], 'DRAFT') ?? '';
        addSlide(notify: false);
        final template = initialTemplateId;
        if (template != null) await applyTemplate(template);
      } else {
        _applyRow(await _api.storyDetail(storyId!, scope));
        _applySlides(await _api.listItems(storyId!, scope));
      }
      saveStatus = StorySaveStatus.saved;
    } on CommerceApiException catch (error) {
      saveError = error.message;
      saveStatus = StorySaveStatus.failed;
    } catch (_) {
      saveError = 'ساختار ادیتور از سرور خوانده نشد.';
      saveStatus = StorySaveStatus.failed;
    }
    loading = false;
    notifyListeners();
  }

  void _applyRow(StoryAdminRow row) {
    storyId = row.id;
    title = row.title;
    description = row.description;
    audienceType = canonicalStoryAudience(row.audienceType);
    audienceRules = deepCloneMap(row.audienceRules);
    roleTargetIds = List.of(row.roleTargetIds);
    priority = row.priority;
    sortOrder = row.sortOrder;
    isFeatured = row.isFeatured;
    isActive = row.isActive;
    reactionsEnabled = row.reactionsEnabled;
    startsAt = row.startsAt;
    endsAt = row.endsAt;
    serverVersion = row.version;
    status = row.status;
    statusLabel = row.statusLabel;
    effectiveStatus = row.effectiveStatus;
    effectiveStatusLabel = row.effectiveStatusLabel;
    coverUrl = row.coverUrl;
    if (row.mediaBytesLimit > 0) {
      mediaBytesUsed = row.mediaBytesUsed;
      mediaBytesLimit = row.mediaBytesLimit;
    }
    sourceTemplateId = row.sourceTemplateId;
  }

  void _applySlides(List<StoryItemAdmin> rows) {
    slides
      ..clear()
      ..addAll(rows.map(StorySlideDraft.fromRow));
    selectedIndex = slides.isEmpty
        ? 0
        : selectedIndex.clamp(0, slides.length - 1);
    selectedLayerId = null;
  }

  static String _firstChoice(List<StoryChoice>? choices) =>
      (choices == null || choices.isEmpty) ? '' : choices.first.value;

  // ---------------------------------------------------------------------------
  //  تاریخچه
  // ---------------------------------------------------------------------------

  /// `burst` برای کشیدن/تغییر اندازهٔ پیوسته: فقط یک snapshot در شروع ژست؛
  /// بقیهٔ فریم‌ها تا `endBurst` تاریخچه نمی‌سازند (jsonEncode سنگین است).
  bool _burstHistoryArmed = false;

  void pushHistory({bool burst = false}) {
    if (burst) {
      if (_burstHistoryArmed) return;
      _burstHistoryArmed = true;
      _undo.add(_snapshot());
      if (_undo.length > _historyLimit) _undo.removeAt(0);
      _redo.clear();
      return;
    }
    _burstHistoryArmed = false;
    _historyBurst?.cancel();
    _historyBurst = null;
    _undo.add(_snapshot());
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (isReadOnly || _undo.isEmpty) return;
    _take(_undo, _redo);
  }

  void redo() {
    if (isReadOnly || _redo.isEmpty) return;
    _take(_redo, _undo);
  }

  void _take(List<_Snapshot> from, List<_Snapshot> to) {
    _historyBurst?.cancel();
    _historyBurst = null;
    _burstHistoryArmed = false;
    to.add(_snapshot());
    _restore(from.removeLast());
  }

  _Snapshot _snapshot() => _Snapshot(
    _headerPayload(full: true),
    jsonEncode(slides.map(_slideJson).toList()),
    selectedIndex,
    selectedLayerId,
  );

  void _restore(_Snapshot snapshot) {
    _applyHeader(snapshot.header);
    final decoded = jsonDecode(snapshot.slidesJson) as List<dynamic>;
    slides
      ..clear()
      ..addAll(
        decoded.map((item) => _slideFromJson(item as Map<String, dynamic>)),
      );
    selectedIndex = slides.isEmpty
        ? 0
        : snapshot.selected.clamp(0, slides.length - 1);
    final layer = snapshot.selectedLayer;
    selectedLayerId = (layer != null && selectedSlide?.layer(layer) != null)
        ? layer
        : null;
    markDirty();
    notifyListeners();
  }

  Map<String, dynamic> _slideJson(StorySlideDraft slide) => {
    'id': slide.id,
    'item_type': slide.itemType,
    'duration': slide.durationMs,
    'transition': slide.transition,
    'is_active': slide.isActive,
    'doc': slide.doc,
    'cta': slide.cta.toJson(),
    'image_url': slide.imageUrl,
    'video_url': slide.videoUrl,
    'thumbnail_url': slide.thumbnailUrl,
    'image_asset': slide.imageAssetId,
    'video_asset': slide.videoAssetId,
    'media_meta': slide.mediaMeta,
    'media_start_ms': slide.mediaStartMs,
    'pending_uploads': slide.pendingUploads,
    'dirty': slide.dirty,
    'order_dirty': slide.orderDirty,
  };

  StorySlideDraft _slideFromJson(Map<String, dynamic> json) =>
      StorySlideDraft(
          id: (json['id'] as num?)?.toInt(),
          itemType: json['item_type'] as String,
          durationMs: (json['duration'] as num).toInt(),
          transition: json['transition'] as String,
          isActive: json['is_active'] as bool,
          doc: json['doc'] as Map<String, dynamic>,
          cta: StoryCtaDraft.fromJson(json['cta'] as Map<String, dynamic>),
          imageUrl: json['image_url'] as String?,
          videoUrl: json['video_url'] as String?,
          thumbnailUrl: json['thumbnail_url'] as String?,
          imageAssetId: json['image_asset'] as String?,
          videoAssetId: json['video_asset'] as String?,
          mediaMeta: json['media_meta'] as Map<String, dynamic>,
          mediaStartMs: (json['media_start_ms'] as num?)?.toInt() ?? 0,
          pendingUploads: (json['pending_uploads'] as List).cast<String>(),
        )
        ..dirty = json['dirty'] as bool
        ..orderDirty = json['order_dirty'] as bool;

  // ---------------------------------------------------------------------------
  //  آلوده/ذخیرهٔ خودکار
  // ---------------------------------------------------------------------------

  /// فقط وضعیت «ذخیره‌نشده». ذخیرهٔ خودکار حذف شده تا تایپ ادیتور قفل نشود.
  void markDirty() {
    if (saveStatus != StorySaveStatus.saving) {
      saveStatus = StorySaveStatus.unsaved;
    }
    saveError = null;
    _autosave?.cancel();
    _autosave = null;
    // پارامتر سازنده برای تست‌های قدیمی خوانده می‌شود؛ دیگر تایمر نمی‌سازد.
    assert(autosaveAfter >= Duration.zero);
  }

  void _notify({bool burst = false}) {
    if (burst) {
      // فقط بوم — نه نوار ابزار، نه دیالوگ ذخیره، نه شبکه.
      canvasEpoch.value++;
      return;
    }
    _uiBurst?.cancel();
    _uiBurst = null;
    notifyListeners();
  }

  /// هر تغییر سند از همین‌جا رد می‌شود: یک قدم تاریخچه + زمان‌بندی ذخیره.
  void touch({bool burst = false}) {
    pushHistory(burst: burst);
    markDirty();
    notifyListeners();
  }

  /// ذخیرهٔ سند. درخواست‌ها پشتِ سرِ هم می‌نشینند: درخواستی که حینِ یک فلوش
  /// می‌رسد هرگز با `false` بی‌پاسخ نمی‌ماند، وگرنه «انتشار» پیش از رفتنِ
  /// اسلایدِ تازه روی سرور اجرا می‌شود و سرور می‌گوید استوری اسلاید فعال ندارد.
  Future<bool> save() {
    if (isReadOnly) return Future.value(false);
    final next = _saveQueue.then((_) => _saveNow());
    _saveQueue = next.then<void>((_) {}, onError: (_) {});
    return next;
  }

  Future<bool> _saveNow() async {
    if (title.trim().isEmpty) {
      saveError = 'عنوان استوری لازم است.';
      saveStatus = StorySaveStatus.failed;
      notifyListeners();
      return false;
    }
    _autosave?.cancel();
    _savingInProgress = true;
    saveStatus = StorySaveStatus.saving;
    saveError = null;
    conflictMessage = null;
    notifyListeners();
    try {
      await _flush();
      saveStatus = StorySaveStatus.saved;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
    } catch (_) {
      saveError = 'ذخیره نشد.';
      saveStatus = StorySaveStatus.failed;
    }
    _savingInProgress = false;
    notifyListeners();
    return saveStatus == StorySaveStatus.saved;
  }

  void _absorbWriteError(CommerceApiException error) {
    saveError = error.message;
    if (error.code == conflictCode) {
      final server = error.details['server_version'];
      conflictMessage =
          'نسخهٔ تازه‌تر روی سرور است'
          '${server is num ? ' (نسخهٔ ${server.toInt()})' : ''}.';
    }
    final blockers = error.details['blockers'];
    publishBlockers = blockers is List ? blockers.cast<String>() : const [];
    saveStatus = StorySaveStatus.failed;
  }

  Future<void> _flush() async {
    await _ensureStory();
    final header = _headerPayload();
    if (header.isNotEmpty) {
      _absorbRow(
        await _api.updateStory(
          storyId!,
          {...header, 'version': serverVersion},
          scope,
          patch: true,
        ),
      );
    }
    for (final slide
        in slides.where((item) => item.dirty).toList(growable: false)) {
      final saved = await _api.saveItem(
        storyId!,
        slide.toWritePayload(order: slides.indexOf(slide) + 1),
        scope,
      );
      _absorbSlide(slide, saved);
    }
    if (slides.any((slide) => slide.orderDirty)) {
      final ids = slides
          .where((slide) => slide.id != null)
          .map((slide) => slide.id!)
          .toList(growable: false);
      if (ids.length == slides.length) {
        _applySlides(await _api.reorderItems(storyId!, ids, scope));
      }
    }
  }

  /// سربرگ نوشتنی — فقط کلیدهایی که از آخرین ذخیره دست‌خورده‌اند (یا همه،
  /// برای تاریخچه و ساختِ نخستین نسخه).
  Map<String, dynamic> _headerPayload({bool full = false}) {
    Object? pick(String key, Object? value) =>
        full || _headerTouched.contains(key) ? value : null;

    return {
      if (pick('title', title.trim()) != null) 'title': title.trim(),
      if (pick('description', description) != null) 'description': description,
      if (pick('audience_type', audienceType) != null && audienceType != '')
        'audience_type': audienceType,
      if (pick('audience_rules', audienceRules) != null)
        'audience_rules': audienceRules,
      if (pick('role_target_ids', roleTargetIds) != null)
        'role_target_ids': roleTargetIds,
      if (pick('priority', priority) != null) 'priority': priority,
      if (pick('sort_order', sortOrder) != null) 'sort_order': sortOrder,
      if (pick('is_featured', isFeatured) != null) 'is_featured': isFeatured,
      if (pick('is_active', isActive) != null) 'is_active': isActive,
      if (pick('reactions_enabled', reactionsEnabled) != null)
        'reactions_enabled': reactionsEnabled,
      if (pick('starts_at', startsAt) != null && startsAt != null)
        'starts_at': startsAt!.toUtc().toIso8601String(),
      if (pick('ends_at', endsAt) != null && endsAt != null)
        'ends_at': endsAt!.toUtc().toIso8601String(),
    };
  }

  void _applyHeader(Map<String, dynamic> header) {
    title = header['title'] as String? ?? title;
    description = header['description'] as String? ?? description;
    audienceType = canonicalStoryAudience(
      header['audience_type'] as String? ?? audienceType,
    );
    if (header['audience_rules'] is Map<String, dynamic>) {
      audienceRules = header['audience_rules'] as Map<String, dynamic>;
    }
    final roles = header['role_target_ids'];
    if (roles is List) {
      roleTargetIds = roles.map((e) => (e as num).toInt()).toList();
    }
    priority = (header['priority'] as num?)?.toInt() ?? priority;
    sortOrder = (header['sort_order'] as num?)?.toInt() ?? sortOrder;
    isFeatured = header['is_featured'] as bool? ?? isFeatured;
    isActive = header['is_active'] as bool? ?? isActive;
    reactionsEnabled = header['reactions_enabled'] as bool? ?? reactionsEnabled;
    startsAt = _parseDate(header['starts_at']) ?? startsAt;
    endsAt = _parseDate(header['ends_at']) ?? endsAt;
  }

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.tryParse('$value');

  // -- نوشتن سربرگ از UI ----------------------------------------------------

  void setTitle(String value) =>
      _writeHeader('title', () => title = value, burst: true);

  void setDescription(String value) =>
      _writeHeader('description', () => description = value, burst: true);

  void setAudienceType(String value) {
    value = canonicalStoryAudience(value);
    if (value.isEmpty) value = 'ALL';
    if (isReadOnly || audienceType == value) return;
    pushHistory();
    audienceType = value;
    // قوانین مخاطب به نوع مخاطب گره خورده‌اند؛ بی‌اعتبار نمانند.
    audienceRules = <String, dynamic>{};
    roleTargetIds = <int>[];
    _headerTouched.addAll({
      'audience_type',
      'audience_rules',
      'role_target_ids',
    });
    markDirty();
    notifyListeners();
  }

  void setAudienceRule(String key, Object? value) {
    if (isReadOnly) return;
    pushHistory();
    if (value == null || (value is List && value.isEmpty)) {
      audienceRules.remove(key);
    } else {
      audienceRules[key] = value;
    }
    _headerTouched.add('audience_rules');
    markDirty();
    notifyListeners();
  }

  void setRoleTargetIds(List<int> ids) =>
      _writeHeader('role_target_ids', () => roleTargetIds = List.of(ids));

  void setWindow({DateTime? starts, DateTime? ends}) {
    if (isReadOnly || (starts == null && ends == null)) return;
    pushHistory();
    if (starts != null) startsAt = starts;
    if (ends != null) endsAt = ends;
    _headerTouched.addAll({
      if (starts != null) 'starts_at',
      if (ends != null) 'ends_at',
    });
    markDirty();
    notifyListeners();
  }

  void clearWindow() {
    if (isReadOnly) return;
    pushHistory();
    startsAt = null;
    endsAt = null;
    _headerTouched.addAll({'starts_at', 'ends_at'});
    markDirty();
    notifyListeners();
  }

  void setFeatured(bool value) =>
      _writeHeader('is_featured', () => isFeatured = value);

  void setActive(bool value) =>
      _writeHeader('is_active', () => isActive = value);

  void setReactionsEnabled(bool value) =>
      _writeHeader('reactions_enabled', () => reactionsEnabled = value);

  void setPriority(int value) =>
      _writeHeader('priority', () => priority = value);

  void setSortOrder(int value) =>
      _writeHeader('sort_order', () => sortOrder = value);

  void _writeHeader(String key, void Function() apply, {bool burst = false}) {
    if (isReadOnly) return;
    // تاریخچه وضعیت «پیش از» تغییر را می‌گیرد، پس اول pushHistory.
    // burst: یک قدم برای کل رشتهٔ تایپ، نه هر نویسه — و بدون rebuild شِل.
    pushHistory(burst: burst);
    apply();
    _headerTouched.add(key);
    markDirty();
    if (burst) return;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  //  اسلایدها
  // ---------------------------------------------------------------------------

  bool addSlide({bool notify = true}) {
    if (isReadOnly) return false;
    if (slides.length >= limits.maxItems) {
      saveError = 'حداکثر ${limits.maxItems} اسلاید مجاز است.';
      if (notify) notifyListeners();
      return false;
    }
    pushHistory();
    slides.add(
      StorySlideDraft(
        itemType: 'TEXT',
        durationMs: limits.defaultDurationMs,
        transition: _firstChoice(meta?.transitions),
        doc: newSlideDoc(meta),
      )..dirty = true,
    );
    selectedIndex = slides.length - 1;
    selectedLayerId = slides.last.layers.isEmpty
        ? null
        : '${slides.last.layers.first['id']}';
    markDirty();
    if (notify) notifyListeners();
    return true;
  }

  void selectSlide(int index) {
    if (index < 0 || index >= slides.length || index == selectedIndex) return;
    selectedIndex = index;
    selectedLayerId = null;
    selectionTick.value++;
    canvasEpoch.value++;
    notifyListeners();
  }

  /// حذف اسلاید — اگر روی سرور باشد اول همان‌جا حذف می‌شود تا فهرست محلی
  /// با واقعیت یکی بماند.
  Future<bool> removeSlide(int index) async {
    if (isReadOnly) return false;
    if (index < 0 || index >= slides.length) return false;
    if (slides.length == 1) {
      saveError = 'استوری بدون اسلاید منتشر نمی‌شود.';
      notifyListeners();
      return false;
    }
    final slide = slides[index];
    final id = slide.id;
    if (id != null) {
      try {
        await _api.deleteItem(storyId!, id, scope);
      } on CommerceApiException catch (error) {
        _absorbWriteError(error);
        notifyListeners();
        return false;
      }
    }
    pushHistory();
    slides.removeAt(index);
    if (selectedIndex >= slides.length) selectedIndex = slides.length - 1;
    selectedLayerId = null;
    for (final rest in slides) {
      rest.orderDirty = true;
    }
    markDirty();
    notifyListeners();
    return true;
  }

  bool duplicateSlide(int index) {
    if (isReadOnly) return false;
    if (index < 0 || index >= slides.length) return false;
    final source = slides[index];
    if (slides.length >= limits.maxItems) {
      saveError = 'حداکثر ${limits.maxItems} اسلاید مجاز است.';
      notifyListeners();
      return false;
    }
    pushHistory();
    final copy = StorySlideDraft(
      itemType: source.itemType,
      durationMs: source.durationMs,
      transition: source.transition,
      isActive: source.isActive,
      doc: deepCloneMap(source.doc),
      cta: StoryCtaDraft(
        label: source.cta.label,
        targetType: source.cta.targetType,
        targetId: source.cta.targetId,
        targetValue: source.cta.targetValue,
      ),
      imageUrl: source.imageUrl,
      videoUrl: source.videoUrl,
      thumbnailUrl: source.thumbnailUrl,
      mediaMeta: deepCloneMap(source.mediaMeta),
      mediaStartMs: source.mediaStartMs,
    )..dirty = true;
    slides.insert(index + 1, copy);
    selectedIndex = index + 1;
    selectedLayerId = null;
    for (var position = index + 1; position < slides.length; position++) {
      slides[position].orderDirty = true;
    }
    markDirty();
    notifyListeners();
    return true;
  }

  /// جابه‌جایی نوار اسلایدها — ترتیب تا `/items/reorder/` محلی است.
  void moveSlide(int from, int to) {
    if (isReadOnly) return;
    if (from == to || from < 0 || from >= slides.length) return;
    final target = to.clamp(0, slides.length - 1);
    if (target == from) return;
    pushHistory();
    final slide = slides.removeAt(from);
    slides.insert(target, slide);
    slide.orderDirty = true;
    if (selectedIndex == from) {
      selectedIndex = target;
    } else if (from < selectedIndex && target >= selectedIndex) {
      selectedIndex -= 1;
    } else if (from > selectedIndex && target <= selectedIndex) {
      selectedIndex += 1;
    }
    markDirty();
    notifyListeners();
  }

  // در حالت فقط‌خواندنی هیچ نوشتنی به سند نمی‌رسد: سرور هم ۴۰۳ می‌دهد، اما
  // ادیتور نباید وانمود کند که چیزی را تغییر داده است.
  void setSlideType(StorySlideDraft slide, String value) {
    if (isReadOnly || slide.itemType == value) return;
    pushHistory();
    slide.itemType = value;
    // بدون این، `_flush` اسلاید را سرجایش نمی‌فرستد و نوع فقط محلی می‌ماند.
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  void setSlideDuration(StorySlideDraft slide, int milliseconds) {
    if (isReadOnly) return;
    final clamped = milliseconds.clamp(_minDurationMs, _maxDurationMs);
    if (slide.durationMs == clamped) return;
    slide.durationMs = clamped;
    slide.dirty = true;
    pushHistory(burst: true);
    markDirty();
  }

  /// پنجرهٔ پخشِ این اسلاید داخل فایلِ ویدیو (میلی‌ثانیه از ابتدای فایل).
  void setSlideMediaStart(StorySlideDraft slide, int milliseconds) {
    if (isReadOnly) return;
    final start = milliseconds < 0 ? 0 : milliseconds;
    if (slide.mediaStartMs == start) return;
    slide.mediaStartMs = start;
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  void setSlideTransition(StorySlideDraft slide, String value) {
    if (isReadOnly || slide.transition == value) return;
    pushHistory();
    slide.transition = value;
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  void setSlideActive(StorySlideDraft slide, bool value) {
    if (isReadOnly || slide.isActive == value) return;
    pushHistory();
    slide.isActive = value;
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  void setSlideCta(StorySlideDraft slide, StoryCtaDraft value) {
    if (isReadOnly) return;
    pushHistory();
    slide.cta = value;
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  //  لایه‌ها
  // ---------------------------------------------------------------------------

  void selectLayer(String? id) {
    if (selectedLayerId == id) return;
    selectedLayerId = id;
    selectionTick.value++;
    notifyListeners();
  }

  /// لایهٔ تازه — تنها راه ساختِ لایه در سند. انواع نیازمندِ منبع بی‌`fields`
  /// واقعی ساخته نمی‌شوند، تا لایهٔ ناکامل در سند نماند.
  bool addLayer(
    String type, {
    Map<String, Object?> fields = const {},
    StoryDocDefaults? defaults,
  }) {
    if (isReadOnly) return false;
    if (kStoryLayerNeedsSource.contains(type) && !_hasSource(type, fields)) {
      return false;
    }
    final slide = selectedSlide;
    if (slide == null) return false;
    if (slide.layers.length >= limits.maxLayers) {
      saveError = 'حداکثر ${limits.maxLayers} لایه در هر اسلاید مجاز است.';
      notifyListeners();
      return false;
    }
    pushHistory();
    final layer = newLayerDraft(
      type,
      id: _newLayerId(slide),
      zIndex: slide.nextZIndex(),
      defaults: defaults ?? StoryDocDefaults.now(),
    );
    fields.forEach((key, value) {
      if (value != null) layer[key] = value;
    });
    slide.layers.add(layer);
    slide.dirty = true;
    selectedLayerId = '${layer['id']}';
    markDirty();
    notifyListeners();
    return true;
  }

  /// «منبع دارد؟» — تصویر/استیکر فایلِ آپلودشده می‌خواهد و منشن یک هدف زنده.
  bool _hasSource(String type, Map<String, Object?> fields) {
    if (type == 'MENTION') {
      final entity = fields['entity_type'];
      return entity is String &&
          entity.isNotEmpty &&
          (fields['entity_id'] as num?)?.toInt() != null;
    }
    final asset = fields['asset_id'];
    return asset is String && asset.isNotEmpty;
  }

  /// لایهٔ تصویر/استیکر — فقط بعد از آپلود موفقِ همان فایل.
  bool addSourceLayer({
    required String type,
    required String assetId,
    required String src,
  }) {
    final sticker = type == 'STICKER';
    return addLayer(
      type,
      fields: {'asset_id': assetId, 'src': src},
      defaults: sticker
          ? const StoryDocDefaults(
              x: 0.34,
              y: 0.3,
              width: 0.32,
              height: 0.32,
              endsAtIso: '',
            )
          : const StoryDocDefaults(
              x: 0,
              y: 0,
              width: 1,
              height: 1,
              endsAtIso: '',
            ),
    );
  }

  String _newLayerId(StorySlideDraft slide) {
    final taken = slide.layers.map((layer) => '${layer['id']}').toSet();
    final base = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    for (var attempt = 0; attempt < 100; attempt++) {
      final id = 'el$base-$attempt';
      if (!taken.contains(id)) return id;
    }
    return 'el-fallback-${slide.layers.length}';
  }

  void updateLayer(
    String layerId,
    Map<String, Object?> patch, {
    bool burst = false,
  }) {
    final slide = selectedSlide;
    final layer = slide?.layer(layerId);
    if (isReadOnly || slide == null || layer == null) return;
    pushHistory(burst: burst);
    patch.forEach((key, value) {
      if (value == null) {
        layer.remove(key);
      } else {
        layer[key] = value;
      }
    });
    slide.dirty = true;
    if (burst) {
      // ویرایش زنده = فقط بوم محلی؛ ذخیره/شِل بعد از رها کردن انگشت.
      canvasEpoch.value++;
      return;
    }
    markDirty();
    notifyListeners();
  }

  /// پایان ژست پیوسته (pointer up). یک‌بار شِل را هم‌گام کن — هنوز بدون save شبکه.
  void endBurst() {
    _uiBurst?.cancel();
    _uiBurst = null;
    _historyBurst?.cancel();
    _historyBurst = null;
    _burstHistoryArmed = false;
    markDirty();
    canvasEpoch.value++;
    notifyListeners();
  }

  /// کشیدن/کوچک‌نمایی روی بوم — واحد، نرمال‌شدهٔ سرور (۰..۱) است.
  void setLayerGeometry(
    String layerId, {
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    bool burst = false,
  }) {
    updateLayer(layerId, {
      'x': ?x,
      'y': ?y,
      'width': ?width,
      'height': ?height,
      'rotation': ?rotation,
    }, burst: burst);
  }

  void setLayerVisible(String layerId, bool visible) =>
      updateLayer(layerId, {'visible': visible});

  void setLayerLocked(String layerId, bool locked) =>
      updateLayer(layerId, {'locked': locked});

  void nudgeZIndex(String layerId, int delta) {
    if (isReadOnly) return;
    final slide = selectedSlide;
    final layer = slide?.layer(layerId);
    if (slide == null || layer == null) return;
    pushHistory();
    layer['z_index'] = ((layer['z_index'] as num?)?.toInt() ?? 0) + delta;
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  void removeLayer(String layerId) {
    if (isReadOnly) return;
    final slide = selectedSlide;
    if (slide == null) return;
    final index = slide.layers.indexWhere(
      (layer) => '${layer['id']}' == layerId,
    );
    if (index < 0) return;
    pushHistory();
    slide.layers.removeAt(index);
    slide.dirty = true;
    if (selectedLayerId == layerId) selectedLayerId = null;
    markDirty();
    notifyListeners();
  }

  /// تکثیر لایهٔ انتخاب‌شده با کمی جابه‌جایی — برای ادیتور ساده/پیشرفته.
  bool duplicateLayer(String layerId) {
    if (isReadOnly) return false;
    final slide = selectedSlide;
    if (slide == null) return false;
    final index = slide.layers.indexWhere(
      (layer) => '${layer['id']}' == layerId,
    );
    if (index < 0) return false;
    if (slide.layers.length >= limits.maxLayers) {
      saveError = 'حداکثر ${limits.maxLayers} لایه در هر اسلاید مجاز است.';
      notifyListeners();
      return false;
    }
    pushHistory();
    final copy = deepCloneMap(slide.layers[index]);
    final x = (copy['x'] as num?)?.toDouble() ?? 0;
    final y = (copy['y'] as num?)?.toDouble() ?? 0;
    final width = (copy['width'] as num?)?.toDouble() ?? 0.3;
    final height = (copy['height'] as num?)?.toDouble() ?? 0.3;
    copy['id'] = _newLayerId(slide);
    copy['z_index'] = slide.nextZIndex();
    final maxX = (1.0 - width) < 0 ? 0.0 : (1.0 - width);
    final maxY = (1.0 - height) < 0 ? 0.0 : (1.0 - height);
    copy['x'] = (x + 0.04).clamp(0.0, maxX);
    copy['y'] = (y + 0.04).clamp(0.0, maxY);
    copy['locked'] = false;
    slide.layers.add(copy);
    slide.dirty = true;
    selectedLayerId = '${copy['id']}';
    markDirty();
    notifyListeners();
    return true;
  }

  void setBackground(Map<String, Object?> patch) {
    if (isReadOnly) return;
    final slide = selectedSlide;
    if (slide == null) return;
    pushHistory();
    final background = slide.background;
    patch.forEach((key, value) {
      if (value == null) {
        background.remove(key);
      } else {
        background[key] = value;
      }
    });
    slide.dirty = true;
    markDirty();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  //  رسانه و آپلود
  // ---------------------------------------------------------------------------

  /// آپلود رسانهٔ اسلاید. ویدیو باید به `item_id` ببندد، پس اول همان اسلاید
  /// ذخیره می‌شود؛ تصویرِ لایه/پس‌زمینه بی‌`item_id` می‌رود و سرور با ارجاعِ
  /// `asset_id` آن را به اسلاید می‌چسباند.
  Future<StoryUploadTask?> startUpload({
    required StorySlideDraft slide,
    required String mediaType,
    required StoryUploadTarget target,
    String? filePath,
    Uint8List? bytes,
    String filename = 'media',
    int? declaredDurationMs,
    String? replaceLayerId,
  }) async {
    if (isReadOnly) return null;
    if (filePath == null && bytes == null) return null;
    if (storyId == null) {
      if (title.trim().isEmpty) {
        saveError = 'برای آپلود، اول عنوان استوری را بنویسید و ذخیره کنید.';
        notifyListeners();
        return null;
      }
      await save();
    }
    final id = storyId;
    if (id == null) return null;

    // آپلود تکراری همان اسلاید/هدف را قطع کن تا فایل دوبل ساخته نشود.
    for (final existing in List<StoryUploadTask>.from(uploads)) {
      if (identical(existing.slide, slide) &&
          existing.target == target &&
          existing.isPending) {
        cancelUpload(existing);
      }
    }

    final task =
        StoryUploadTask(
            slide: slide,
            mediaType: mediaType.toUpperCase(),
            target: target,
            filename: filename,
          )
          ..filePath = filePath
          ..bytes = bytes
          ..replaceLayerId = replaceLayerId;
    uploads.add(task);
    _syncUploadBusy();
    notifyListeners();

    // ویدیو هم مثل تصویر فقط آپلود می‌شود؛ اتصال به آیتم در انتشار/ذخیرهٔ نهایی.
    // ذخیرهٔ میانی سند هنگام ویرایش ممنوع است.
    try {
      final asset = await _api.uploadAsset(
        id,
        mediaType: task.mediaType,
        filePath: filePath,
        bytes: bytes,
        filename: filename,
        itemId: null,
        declaredDurationMs: declaredDurationMs,
        scope: scope,
        onProgress: (sent, total) {
          final next = total <= 0 ? 0.0 : (sent / total).clamp(0.0, 1.0);
          // فقط جلو رفتن واقعی را نشان بده — پرش کاذب به ۱۰۰٪ قبل از پاسخ سرور نه.
          if (next < task.fraction) return;
          task.fraction = next;
          // نوار پیشرفت؛ rebuild سبک با throttle کوتاه.
          if (_uiBurst != null) return;
          _uiBurst = Timer(const Duration(milliseconds: 80), () {
            _uiBurst = null;
            uploadFraction.value = task.fraction;
          });
        },
        cancelToken: task.cancelToken,
      );
      task.fraction = 1;
      uploadFraction.value = 1;
      _applyUploadedAsset(task, asset);
      task.finished = true;
      // رسانه همین الان روی بوم محلی؛ ذخیرهٔ سرور فقط با «انتشار/تایید».
      slide.dirty = true;
      markDirty();
      _syncUploadBusy();
      notifyListeners();
    } on CommerceApiException catch (error) {
      if (task.cancelToken.isCancelled) {
        uploads.remove(task);
      } else {
        // فقط بعد از شکست واقعی — نه وسط ارسال طولانی.
        task.error = error.message;
      }
    } catch (_) {
      task.error = task.cancelToken.isCancelled ? null : 'آپلود ناموفق بود.';
      if (task.error == null) uploads.remove(task);
    }
    _syncUploadBusy();
    notifyListeners();
    return task;
  }

  void _syncUploadBusy() {
    final pending = runningUploads;
    uploadBusyCount.value = pending.length;
    uploadFraction.value = pending.isEmpty
        ? 0
        : pending.first.fraction.clamp(0.0, 1.0);
  }

  void _applyUploadedAsset(StoryUploadTask task, UploadedStoryAsset asset) {
    final slide = task.slide;
    switch (task.target) {
      case StoryUploadTarget.slideMedia:
        if (task.mediaType == 'VIDEO') {
          slide.videoUrl = asset.url;
          slide.videoAssetId = asset.assetId;
          // ویدیو جای تصویر اسلاید را می‌گیرد.
          slide.imageUrl = null;
          slide.imageAssetId = null;
        } else {
          slide.imageUrl = asset.url;
          slide.thumbnailUrl = asset.thumbnailUrl;
          slide.imageAssetId = asset.assetId;
          slide.videoUrl = null;
          slide.videoAssetId = null;
        }
        slide.mediaMeta = deepCloneMap(asset.meta);
        slide.pendingUploads = <String>[];
        // لایهٔ IMAGE تمام‌صفحهٔ تکراری را بردار تا در Viewer دوبل دیده نشود.
        _stripFullscreenImageLayers(slide);
      case StoryUploadTarget.background:
        slide.background
          ..['type'] = 'image'
          ..['asset_id'] = asset.assetId
          ..['src'] = asset.url ?? '';
      case StoryUploadTarget.layerImage:
        final replace = task.replaceLayerId;
        if (replace == null) {
          addSourceLayer(
            type: 'IMAGE',
            assetId: asset.assetId,
            src: asset.url ?? '',
          );
        } else {
          updateLayer(replace, {
            'asset_id': asset.assetId,
            'src': asset.url ?? '',
          });
        }
    }
    slide.dirty = true;
  }

  /// لایه‌های IMAGE تقریباً تمام‌بوم را حذف می‌کند — رسانهٔ اسلاید کافی است.
  void _stripFullscreenImageLayers(StorySlideDraft slide) {
    final before = slide.layers.length;
    slide.layers.removeWhere((raw) {
      if ('${raw['type']}' != 'IMAGE') return false;
      final w = (raw['width'] as num?)?.toDouble() ?? 0;
      final h = (raw['height'] as num?)?.toDouble() ?? 0;
      final x = (raw['x'] as num?)?.toDouble() ?? 0;
      final y = (raw['y'] as num?)?.toDouble() ?? 0;
      return w >= 0.85 && h >= 0.85 && x <= 0.08 && y <= 0.08;
    });
    if (slide.layers.length != before && selectedLayerId != null) {
      final stillThere = slide.layers.any(
        (raw) => '${raw['id']}' == selectedLayerId,
      );
      if (!stillThere) selectedLayerId = null;
    }
  }

  void cancelUpload(StoryUploadTask task) {
    if (!task.cancelToken.isCancelled) {
      task.cancelToken.cancel('کاربر لغو کرد');
    }
    uploads.remove(task);
    _syncUploadBusy();
    notifyListeners();
  }

  Future<StoryUploadTask?> retryUpload(StoryUploadTask task) async {
    uploads.remove(task);
    _syncUploadBusy();
    notifyListeners();
    return startUpload(
      slide: task.slide,
      mediaType: task.mediaType,
      target: task.target,
      filePath: task.filePath,
      bytes: task.bytes,
      filename: task.filename,
      replaceLayerId: task.replaceLayerId,
    );
  }

  // ---------------------------------------------------------------------------
  //  انتشار و گذارها
  // ---------------------------------------------------------------------------

  /// گذارها روی سندِ ذخیره‌نشده جلو نمی‌روند؛ اگر چیزی نوشتنی نبود
  /// (فقط‌خواندنی) گذر آزاد است.
  Future<bool> _saveForTransition() async => isReadOnly || await save();

  /// گیت انتشار: blockers را از سرور می‌خواند (دیالوگ «چه چیزی ناقص است»).
  Future<List<String>> checkPublish() async {
    if (!await _saveForTransition()) {
      publishBlockers = [saveError ?? 'ذخیرهٔ استوری انجام نشد.'];
      notifyListeners();
      return publishBlockers;
    }
    final id = storyId;
    if (id == null) return const ['استوری هنوز ذخیره نشده است.'];
    try {
      publishBlockers = (await _api.publishCheck(id, scope)).blockers;
    } on CommerceApiException catch (error) {
      publishBlockers = [error.message];
    }
    notifyListeners();
    return publishBlockers;
  }

  Future<bool> publish() async {
    if (!await _saveForTransition()) return false;
    final id = storyId;
    if (id == null) return false;
    busy = true;
    notifyListeners();
    try {
      _absorbRow(await _api.publish(id, scope, version: serverVersion));
      publishBlockers = const [];
      saveStatus = StorySaveStatus.saved;
      return true;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> schedule({DateTime? starts, DateTime? ends}) async {
    if (!await _saveForTransition()) return false;
    final id = storyId;
    if (id == null) return false;
    try {
      _absorbRow(
        await _api.schedule(
          id,
          scope,
          startsAt: starts ?? DateTime.now().add(const Duration(minutes: 5)),
          endsAt: ends,
          version: serverVersion,
        ),
      );
      saveStatus = StorySaveStatus.saved;
      return true;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> unpublish() => _transition((id) => _api.unpublish(id, scope));

  Future<bool> archive() => _transition((id) => _api.archive(id, scope));

  /// شناسهٔ استوریِ تازه، یا null اگر نشد (دیالوگ ورودیِ فهرست ادمین همین را
  /// می‌گیرد تا کاربر را به صفحهٔ نسخهٔ تازه ببرد).
  Future<int?> duplicate() async {
    final id = storyId;
    if (id == null) return null;
    if (!await _saveForTransition()) return null;
    try {
      return (await _api.duplicate(id, scope)).id;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
      notifyListeners();
      return null;
    }
  }

  /// «ذخیره به‌عنوان قالب» — سرور از خودِ اسلاید قالب می‌سازد.
  Future<bool> saveSlideAsTemplate(
    StorySlideDraft slide, {
    required String title,
    String category = 'GENERAL',
  }) async {
    final id = slide.id;
    if (id == null) {
      await save();
    }
    final itemId = slide.id;
    if (itemId == null) return false;
    try {
      await _api.templateFromStory(
        itemId,
        title: title,
        category: category,
        scope: scope,
      );
      return true;
    } on CommerceApiException catch (error) {
      saveError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _transition(Future<StoryAdminRow> Function(int id) call) async {
    final id = storyId;
    if (id == null) return false;
    if (!await _saveForTransition()) return false;
    try {
      _absorbRow(await call(id));
      return true;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// اعمال قالب — اسلایدها را سرور می‌سازد، پس سند محلی دوباره خوانده می‌شود
  /// (ادیتور هرگز قالب را خودش روی سند نمی‌ریزد).
  Future<bool> applyTemplate(int templateId) async {
    if (isReadOnly) return false;
    await _ensureStory();
    busy = true;
    notifyListeners();
    try {
      final id = storyId!;
      _absorbRow(await _api.applyTemplate(id, templateId, scope));
      initialTemplateId = null;
      _applySlides(await _api.listItems(id, scope));
      pushHistory();
      saveStatus = StorySaveStatus.saved;
      return true;
    } on CommerceApiException catch (error) {
      _absorbWriteError(error);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _ensureStory() async {
    if (storyId != null) return;
    _absorbRow(
      await _api.createStory({
        ..._headerPayload(full: true),
        'title': title.trim(),
      }, scope),
    );
  }

  void _absorbRow(StoryAdminRow row) {
    storyId = row.id;
    serverVersion = row.version;
    status = row.status;
    statusLabel = row.statusLabel;
    effectiveStatus = row.effectiveStatus;
    effectiveStatusLabel = row.effectiveStatusLabel;
    coverUrl = row.coverUrl ?? coverUrl;
    sourceTemplateId = row.sourceTemplateId ?? sourceTemplateId;
    _headerTouched.clear();
  }

  void _absorbSlide(StorySlideDraft slide, StoryItemAdmin row) {
    slide.id = row.id;
    slide.pendingUploads = List.of(row.pendingUploads);
    slide.imageUrl = row.sourceImageUrl ?? slide.imageUrl;
    slide.videoUrl = row.sourceVideoUrl ?? slide.videoUrl;
    slide.thumbnailUrl = row.thumbnailUrl ?? slide.thumbnailUrl;
    slide.mediaMeta = deepCloneMap(row.mediaMeta);
    slide.mediaStartMs = row.mediaStartMs;
    slide.dirty = false;
    slide.orderDirty = false;
    serverVersion = row.storyVersion;
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _uiBurst?.cancel();
    _historyBurst?.cancel();
    _burstHistoryArmed = false;
    canvasEpoch.dispose();
    selectionTick.dispose();
    uploadFraction.dispose();
    uploadBusyCount.dispose();
    for (final task in runningUploads) {
      if (!task.cancelToken.isCancelled) {
        task.cancelToken.cancel('ادیتور بسته شد');
      }
    }
    super.dispose();
  }
}

/// سند خالیِ اسلاید تازه — همان بومِ ۹:۱۶ که `meta/` اعلام می‌کند.
Map<String, dynamic> newSlideDoc(StoryMeta? meta) => {
  'schema_version': meta?.schemaVersion ?? 1,
  'canvas': {
    'width': meta?.canvasWidth ?? 1080,
    'height': meta?.canvasHeight ?? 1920,
    'background': {'type': 'color', 'color': '#101010'},
  },
  'layers': <Map<String, dynamic>>[],
};
