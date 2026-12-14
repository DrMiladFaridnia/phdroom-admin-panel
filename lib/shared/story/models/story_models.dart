// lib/app/models/story/story_models.dart
// نگاشت مستقیم پاسخ‌های API استوری.
//
// دو قانون که کل فایل از آن‌ها پیروی می‌کند:
// ۱) مسیر رسانه هنگام خواندن به URL کامل تبدیل می‌شود؛ هیچ‌کدام از این فیلدها
//    هرگز به سرور برگردانده نمی‌شوند (سریال‌های نوشتن فقط `editor_state` و
//    فیلدهای مجاز را می‌فرستند)، پس دست‌کاری‌شدنشان بی‌خطر است.
// ۲) `editor_state` عیناً به‌صورت همان `Map` نگه داشته می‌شود و `StoryDoc`/
//    `StoryLayer` فقط نمای خواندنی-نوشتنی روی همان نقشه‌اند. این تنها راهی است
//    که موتور رندر و ادیتور یک سند دارند و خروجی ادیتور دوباره همان چیزی است
//    که سرور می‌پذیرد.

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';

/// typeهای لایه — همان مقادیری که `meta/` تحت `layer_types` اعلام می‌کند.
abstract final class StoryLayerType {
  static const text = 'TEXT';
  static const image = 'IMAGE';
  static const video = 'VIDEO';
  static const sticker = 'STICKER';
  static const emoji = 'EMOJI';
  static const shape = 'SHAPE';
  static const cta = 'CTA';
  static const link = 'LINK';
  static const poll = 'POLL';
  static const quiz = 'QUIZ';
  static const mention = 'MENTION';
  static const location = 'LOCATION';
  static const countdown = 'COUNTDOWN';

  static const interactive = {poll, quiz};
}

/// وضعیت‌های استوری (`statuses` در متا).
abstract final class StoryStatusValue {
  static const draft = 'DRAFT';
  static const scheduled = 'SCHEDULED';
  static const published = 'PUBLISHED';
  static const expired = 'EXPIRED';
  static const archived = 'ARCHIVED';
}

int _int(Object? value, [int fallback = 0]) => switch (value) {
  final int v => v,
  final num v => v.toInt(),
  final String v => int.tryParse(v) ?? fallback,
  _ => fallback,
};

int? _intOrNull(Object? value) => value == null ? null : _int(value);

double _double(Object? value, [double fallback = 0]) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v) ?? fallback,
  _ => fallback,
};

bool _bool(Object? value) => value == true || value == 'true' || value == 1;

String _str(Object? value) =>
    value is String ? value : (value?.toString() ?? '');

String? _strOrNull(Object? value) {
  final text = value is String ? value : value?.toString();
  if (text == null) return null;
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _date(Object? value) {
  final text = _strOrNull(value);
  return text == null ? null : DateTime.tryParse(text)?.toLocal();
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _mapList(Object? value) => value is List
    ? value.map((row) => _map(row)).toList(growable: false)
    : const [];

List<int> _intList(Object? value) => value is List
    ? value.map((row) => _int(row)).toList(growable: false)
    : const [];

/// یک واژهٔ `{value, label}` که سرور با نام فارسی می‌فرستد.
class StoryChoice {
  final String value;
  final String label;

  const StoryChoice({required this.value, required this.label});

  factory StoryChoice.fromJson(Map<String, dynamic> json) =>
      StoryChoice(value: _str(json['value']), label: _str(json['label']));

  static List<StoryChoice> listFrom(Object? value) =>
      _mapList(value).map(StoryChoice.fromJson).toList(growable: false);
}

/// همان واژگان `AudienceType` در `stories/enums.py` — اگر `meta/` نرسد
/// فرم خالی و پیام انگلیسی نشان ندهد.
const List<StoryChoice> kFallbackStoryAudienceTypes = <StoryChoice>[
  StoryChoice(value: 'ALL', label: 'همه'),
  StoryChoice(value: 'CUSTOMERS', label: 'متقاضیان'),
  StoryChoice(value: 'STAFF', label: 'کادر سازمان'),
];

/// CUSTOMER/ROLE قدیمی را به مقدار واقعی سرور برمی‌گرداند.
String canonicalStoryAudience(String? raw) {
  final text = (raw ?? '').trim();
  switch (text.toUpperCase()) {
    case '':
      return '';
    case 'ALL':
    case 'EVERYONE':
      return 'ALL';
    case 'CUSTOMER':
    case 'CUSTOMERS':
    case 'APPLICANT':
    case 'APPLICANTS':
      return 'CUSTOMERS';
    case 'ROLE':
    case 'ROLES':
    case 'STAFF':
      return 'STAFF';
    default:
      return text;
  }
}

List<StoryChoice> storyAudienceChoices(List<StoryChoice>? fromServer) {
  if (fromServer != null && fromServer.isNotEmpty) return fromServer;
  return kFallbackStoryAudienceTypes;
}

// ---------------------------------------------------------------------------
//  سند ادیتور (editor_state)
// ---------------------------------------------------------------------------

/// نمای ساختاریافته روی `editor_state` — بدون کپی‌برداشتن، پس ویرایش روی
/// `raw` مستقیماً در همان سند می‌نشیند.
class StoryDoc {
  final Map<String, dynamic> raw;

  const StoryDoc(this.raw);

  static const empty = StoryDoc({
    'schema_version': 1,
    'canvas': {
      'width': 1080,
      'height': 1920,
      'background': {'type': 'color', 'color': '#101010'},
    },
    'layers': <Object>[],
  });

  int get schemaVersion => _int(raw['schema_version'], 1);

  Map<String, dynamic> get canvas => _map(raw['canvas']);

  int get canvasWidth => _int(canvas['width'], 1080);

  int get canvasHeight => _int(canvas['height'], 1920);

  double get aspect => canvasHeight == 0 ? 9 / 16 : canvasWidth / canvasHeight;

  StoryBackground get background => StoryBackground(_map(canvas['background']));

  List<StoryLayer> get layers =>
      _mapList(raw['layers']).map(StoryLayer.new).toList(growable: false);

  Iterable<StoryLayer> layersOf(String type) =>
      layers.where((layer) => layer.type == type);

  StoryLayer? layerById(String id) {
    for (final layer in layers) {
      if (layer.id == id) return layer;
    }
    return null;
  }

  /// تنظیمات غیرمخرب ویرایش ویدیو (در صورت وجود).
  Map<String, dynamic> get videoEdit {
    final rawEdit = raw['video_edit'];
    if (rawEdit is Map<String, dynamic>) return rawEdit;
    if (rawEdit is Map) return Map<String, dynamic>.from(rawEdit);
    return const {};
  }

  Map<String, dynamic> toJson() => raw;
}

class StoryBackground {
  final Map<String, dynamic> raw;

  const StoryBackground(this.raw);

  String get type => _strOrNull(raw['type']) ?? 'color';

  String get color => _strOrNull(raw['color']) ?? '#101010';

  String? get src => _strOrNull(raw['src']);

  String? get assetId => _strOrNull(raw['asset_id']);

  double get opacity =>
      raw.containsKey('opacity') ? _double(raw['opacity'], 1) : 1;

  int get blur => _int(raw['blur']);

  bool get isImage => type == 'image' && (src != null || assetId != null);
}

/// یک لایه روی بوم. موقعیت‌ها نرمال‌شده (۰..۱) هستند؛ تبدیل به پیکسل کار
/// موتور رندر است.
class StoryLayer {
  final Map<String, dynamic> raw;

  const StoryLayer(this.raw);

  String get id => _str(raw['id']);

  String get type => _str(raw['type']);

  double get x => _double(raw['x']);

  double get y => _double(raw['y']);

  double get width => _double(raw['width'], 1);

  double get height => _double(raw['height'], 1);

  double get rotation => _double(raw['rotation']);

  double get opacity =>
      raw.containsKey('opacity') ? _double(raw['opacity'], 1) : 1;

  int get zIndex => _int(raw['z_index']);

  bool get visible => raw['visible'] == null || _bool(raw['visible']);

  bool get locked => _bool(raw['locked']);

  // -- متن
  String get text => _str(raw['text']);

  String get fontFamily => _strOrNull(raw['font_family']) ?? 'Vazirmatn';

  int get fontSize => _int(raw['font_size'], 28);

  int get fontWeight => _int(raw['font_weight'], 400);

  bool get bold => _bool(raw['bold']);

  bool get italic => _bool(raw['italic']);

  bool get underline => _bool(raw['underline']);

  String get color => _strOrNull(raw['color']) ?? '#FFFFFF';

  String? get backgroundColor => _strOrNull(raw['background_color']);

  double get backgroundOpacity => _double(raw['background_opacity'], 1);

  String get align => _strOrNull(raw['align']) ?? 'start';

  String get direction => _strOrNull(raw['direction']) ?? 'rtl';

  double get lineHeight => _double(raw['line_height'], 1.4);

  double get letterSpacing => _double(raw['letter_spacing']);

  bool get autoSize => _bool(raw['auto_size']);

  Map<String, dynamic> get shadow => _map(raw['shadow']);

  String? get strokeColor => _strOrNull(raw['stroke_color']);

  int get strokeWidth => _int(raw['stroke_width']);

  int get borderRadius => _int(raw['border_radius']);

  // -- تصویر / استیکر
  String? get src => _strOrNull(raw['src']);

  String? get assetId => _strOrNull(raw['asset_id']);

  String get fit => _strOrNull(raw['fit']) ?? 'cover';

  bool get flipX => _bool(raw['flip_x']);

  bool get flipY => _bool(raw['flip_y']);

  double get brightness => _double(raw['brightness']);

  double get contrast => _double(raw['contrast']);

  double get saturate => _double(raw['saturate']);

  String? get maskShape => _strOrNull(raw['mask_shape']);

  double get scale => raw.containsKey('scale') ? _double(raw['scale'], 1) : 1;

  String? get label => _strOrNull(raw['label']);

  // -- شکل
  String get shape => _strOrNull(raw['shape']) ?? 'rect';

  String? get fill => _strOrNull(raw['fill']);

  // -- تعامل
  // سرور پیامک را داخل کلید `poll`/`quiz` می‌گذارد؛ سند محلیِ ادیتور همان
  // کلیدها را روی خودِ لایه نگه می‌دارد، پس هر دو شکل خوانده می‌شوند.
  Map<String, dynamic> get poll => _map(raw['poll']);

  Map<String, dynamic> get quiz => _map(raw['quiz']);

  Map<String, dynamic> get pollOrQuiz =>
      poll.isNotEmpty ? poll : (quiz.isNotEmpty ? quiz : raw);

  String get question => _str(pollOrQuiz['question']);

  List<StoryOption> get options => _mapList(
    pollOrQuiz['options'],
  ).map(StoryOption.new).toList(growable: false);

  int get correctIndex => _int(pollOrQuiz['correct_index'], -1);

  bool get showResults => _bool(pollOrQuiz['show_results']);

  bool get multiChoice => _bool(pollOrQuiz['multi']);

  /// مقصد CTA/لینک — `url` فقط در ورودی ادیتور مجاز است و سرور آن را به
  /// `target_value` ترجمه می‌کند.
  String get targetType =>
      (_strOrNull(raw['target_type']) ?? _strOrNull(raw['target']) ?? '')
          .toUpperCase();

  String? get icon => _strOrNull(raw['icon']);

  int? get targetId => _intOrNull(raw['target_id']);

  String get targetValue =>
      _strOrNull(raw['target_value']) ?? _strOrNull(raw['url']) ?? '';

  bool get enabled => raw['enabled'] == null || _bool(raw['enabled']);

  Map<String, dynamic> get style => _map(raw['style']);

  // -- اشاره/مکان/شمارش معکوس
  String get entity => _str(raw['entity_type']);

  int? get entityId => _intOrNull(raw['entity_id']);

  double get latitude => _double(raw['latitude']);

  double get longitude => _double(raw['longitude']);

  DateTime? get endsAt => _date(raw['ends_at']);

  String get char => _str(raw['char']);

  Map<String, dynamic> toJson() => raw;
}

class StoryOption {
  final Map<String, dynamic> raw;

  const StoryOption(this.raw);

  String get id => _str(raw['id']);

  String get label => _str(raw['label']);

  String? get src => _strOrNull(raw['src']);

  Map<String, dynamic> toJson() => raw;
}

// ---------------------------------------------------------------------------
//  بیننده: خوراک و استوری کامل
// ---------------------------------------------------------------------------

class StoryFeedEntry {
  final int storyId;
  final String title;
  final String authorName;
  final String? authorAvatar;
  final String? coverUrl;
  final int itemCount;
  final bool isSeen;
  final bool isFeatured;
  final int? resumeItemId;
  final DateTime? endsAt;
  final bool reactionsEnabled;

  const StoryFeedEntry({
    required this.storyId,
    required this.title,
    this.authorName = '',
    this.authorAvatar,
    required this.coverUrl,
    required this.itemCount,
    required this.isSeen,
    required this.isFeatured,
    required this.resumeItemId,
    required this.endsAt,
    required this.reactionsEnabled,
  });

  factory StoryFeedEntry.fromJson(Map<String, dynamic> json) => StoryFeedEntry(
    storyId: _int(json['story_id']),
    title: _str(json['title']),
    authorName: _str(json['author_name']),
    authorAvatar: MediaUrl.resolve(_strOrNull(json['author_avatar'])),
    coverUrl: MediaUrl.resolve(_strOrNull(json['cover_url'])),
    itemCount: _int(json['item_count']),
    isSeen: _bool(json['is_seen']),
    isFeatured: _bool(json['is_featured']),
    resumeItemId: _intOrNull(json['resume_item_id']),
    endsAt: _date(json['ends_at']),
    reactionsEnabled: _bool(json['reactions_enabled']),
  );

  bool get isExpired => endsAt != null && endsAt!.isBefore(DateTime.now());

  static List<StoryFeedEntry> listFrom(Object? value) =>
      _mapList(value).map(StoryFeedEntry.fromJson).toList(growable: false);
}

class StoryFeedPage {
  final List<StoryFeedEntry> entries;
  final int count;
  final int unseenCount;

  const StoryFeedPage({
    this.entries = const [],
    this.count = 0,
    this.unseenCount = 0,
  });

  factory StoryFeedPage.fromJson(Map<String, dynamic> json) => StoryFeedPage(
    entries: StoryFeedEntry.listFrom(json['results']),
    count: _int(json['count']),
    unseenCount: _int(json['unseen_count']),
  );

  bool get isEmpty => entries.isEmpty;
}

class StoryViewerItem {
  final int id;
  final String itemType;
  final int order;
  final int durationMs;
  final String transition;
  final StoryDoc doc;
  final StoryItemMedia media;
  final StoryCtaState cta;
  final Map<String, StoryInteractionState> interactions;
  final StoryReactionTally reactions;

  const StoryViewerItem({
    required this.id,
    required this.itemType,
    required this.order,
    required this.durationMs,
    required this.transition,
    required this.doc,
    required this.media,
    required this.cta,
    required this.interactions,
    required this.reactions,
  });

  factory StoryViewerItem.fromJson(Map<String, dynamic> json) {
    final render = _map(json['render']);
    final interactions = <String, StoryInteractionState>{};
    for (final row in _map(json['interactions']).entries) {
      interactions[row.key] = StoryInteractionState.fromJson(_map(row.value));
    }
    return StoryViewerItem(
      id: _int(json['id']),
      itemType: _str(json['item_type']),
      order: _int(json['order']),
      durationMs: _int(json['duration'], 5000),
      transition: _strOrNull(json['transition']) ?? 'NONE',
      doc: StoryDoc(render),
      media: StoryItemMedia.fromJson(_map(render['media'])),
      cta: StoryCtaState.fromJson(_map(json['cta'])),
      interactions: Map.unmodifiable(interactions),
      reactions: StoryReactionTally.fromJson(_map(json['reactions'])),
    );
  }

  int get durationSeconds => (durationMs / 1000).round().clamp(1, 120).toInt();

  StoryInteractionState? interactionOf(String elementId) =>
      interactions[elementId];
}

class StoryItemMedia {
  final String? imageUrl;
  final String? videoUrl;
  final String? renderedUrl;
  final String? thumbnailUrl;
  final Map<String, dynamic> meta;

  /// پنجرهٔ این اسلاید داخل فایلِ ویدیو (میلی‌ثانیه از ابتدای فایل).
  /// یک ویدیوی بلند یک فایل می‌ماند و هر اسلاید از همین نقطه seek می‌کند.
  final int startMs;

  const StoryItemMedia({
    this.imageUrl,
    this.videoUrl,
    this.renderedUrl,
    this.thumbnailUrl,
    this.meta = const {},
    this.startMs = 0,
  });

  factory StoryItemMedia.fromJson(Map<String, dynamic> json) => StoryItemMedia(
    imageUrl: MediaUrl.resolve(_strOrNull(json['image_url'])),
    videoUrl: MediaUrl.resolve(_strOrNull(json['video_url'])),
    renderedUrl: MediaUrl.resolve(_strOrNull(json['rendered_url'])),
    thumbnailUrl: MediaUrl.resolve(_strOrNull(json['thumbnail_url'])),
    meta: _map(json['meta']),
    startMs: _int(json['start_ms']),
  );

  String? get video => videoUrl ?? _strOrNull(meta['video_url']);

  bool get hasVideo => video != null;

  bool get hasImage => imageUrl != null || renderedUrl != null;

  String? get still => renderedUrl ?? imageUrl ?? thumbnailUrl;

  int get width => _int(meta['width']);

  int get height => _int(meta['height']);

  /// مدتِ کل فایلِ ویدیو (میلی‌ثانیه)؛ سرور آن را از اعلامِ کلاینت ذخیره می‌کند.
  int get fileDurationMs => _int(meta['duration_ms']);
}

class StoryCtaState {
  final bool available;
  final String targetType;
  final String label;
  final String targetLabel;
  final String targetValue;

  const StoryCtaState({
    this.available = false,
    this.targetType = 'NONE',
    this.label = '',
    this.targetLabel = '',
    this.targetValue = '',
  });

  factory StoryCtaState.fromJson(Map<String, dynamic> json) => StoryCtaState(
    available: _bool(json['available']),
    targetType: _strOrNull(json['target_type']) ?? 'NONE',
    label: _str(json['label']),
    targetLabel: _str(json['target_label']),
    targetValue: _str(json['target_value']),
  );

  bool get isExternalLink => targetType == 'EXTERNAL_URL';

  bool get isInternalRoute => targetType == 'INTERNAL_ROUTE';
}

class StoryInteractionState {
  final String elementId;
  final String kind;
  final bool responded;
  final String? myOptionId;
  final bool? isCorrect;
  final String? correctOptionId;
  final StoryPollResults results;

  const StoryInteractionState({
    required this.elementId,
    required this.kind,
    required this.responded,
    this.myOptionId,
    this.isCorrect,
    this.correctOptionId,
    this.results = const StoryPollResults(),
  });

  factory StoryInteractionState.fromJson(Map<String, dynamic> json) =>
      StoryInteractionState(
        elementId: _str(json['element_id']),
        kind: _strOrNull(json['kind']) ?? 'POLL',
        responded: _bool(json['responded']),
        myOptionId: _strOrNull(json['my_option_id']),
        isCorrect: json['is_correct'] == null
            ? null
            : _bool(json['is_correct']),
        correctOptionId: _strOrNull(json['correct_option_id']),
        results: StoryPollResults.fromJson(_map(json['results'])),
      );

  bool get isQuiz => kind == 'QUIZ';

  StoryInteractionState copyWith({
    bool? responded,
    String? myOptionId,
    bool? isCorrect,
    String? correctOptionId,
    StoryPollResults? results,
  }) => StoryInteractionState(
    elementId: elementId,
    kind: kind,
    responded: responded ?? this.responded,
    myOptionId: myOptionId ?? this.myOptionId,
    isCorrect: isCorrect ?? this.isCorrect,
    correctOptionId: correctOptionId ?? this.correctOptionId,
    results: results ?? this.results,
  );
}

class StoryPollResults {
  final int total;
  final List<StoryPollOptionResult> options;

  const StoryPollResults({this.total = 0, this.options = const []});

  factory StoryPollResults.fromJson(Map<String, dynamic> json) =>
      StoryPollResults(
        total: _int(json['total']),
        options: _mapList(
          json['options'],
        ).map(StoryPollOptionResult.fromJson).toList(growable: false),
      );

  StoryPollOptionResult? optionById(String id) {
    for (final option in options) {
      if (option.id == id) return option;
    }
    return null;
  }
}

class StoryPollOptionResult {
  final String id;
  final String label;
  final int count;
  final double percent;

  const StoryPollOptionResult({
    required this.id,
    required this.label,
    required this.count,
    required this.percent,
  });

  factory StoryPollOptionResult.fromJson(Map<String, dynamic> json) =>
      StoryPollOptionResult(
        id: _str(json['id']),
        label: _str(json['label']),
        count: _int(json['count']),
        percent: _double(json['percent']),
      );
}

class StoryReactionTally {
  final int total;
  final List<StoryReactionCount> byType;

  const StoryReactionTally({this.total = 0, this.byType = const []});

  factory StoryReactionTally.fromJson(Map<String, dynamic> json) =>
      StoryReactionTally(
        total: _int(json['total']),
        byType: _mapList(
          json['by_type'],
        ).map(StoryReactionCount.fromJson).toList(growable: false),
      );

  StoryReactionCount? of(String type) {
    for (final row in byType) {
      if (row.type == type) return row;
    }
    return null;
  }
}

class StoryReactionCount {
  final String type;
  final String label;
  final int count;

  const StoryReactionCount({
    required this.type,
    required this.label,
    required this.count,
  });

  factory StoryReactionCount.fromJson(Map<String, dynamic> json) =>
      StoryReactionCount(
        type: _str(json['type']),
        label: _str(json['label']),
        count: _int(json['count']),
      );
}

/// پاسخ کامل یک استوری برای Viewer.
class StoryViewer {
  final int storyId;
  final String title;
  final String authorName;
  final String? authorAvatar;
  final String description;
  final bool reactionsEnabled;

  /// واژگان انتخاب‌گر واکنش (`reaction_options`) — سرور تصمیم می‌گیرد، نه کلاینت.
  final List<StoryChoice> reactionOptions;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? createdAt;
  final int index;
  final bool isCompleted;

  /// سازندهٔ همین استوری است؟ فقط برای او بازدید و افزودن اسلاید معنا دارد.
  final bool isMine;

  /// مجموع بازدید اسلایدها — فقط وقتی [isMine] پر می‌شود.
  final int views;
  final List<StoryViewerItem> items;

  const StoryViewer({
    required this.storyId,
    required this.title,
    this.authorName = '',
    this.authorAvatar,
    required this.description,
    required this.reactionsEnabled,
    required this.reactionOptions,
    required this.startsAt,
    required this.endsAt,
    this.createdAt,
    required this.index,
    required this.isCompleted,
    this.isMine = false,
    this.views = 0,
    required this.items,
  });

  factory StoryViewer.fromJson(Map<String, dynamic> json) => StoryViewer(
    storyId: _int(json['story_id']),
    title: _str(json['title']),
    authorName: _str(json['author_name']),
    authorAvatar: MediaUrl.resolve(_strOrNull(json['author_avatar'])),
    description: _str(json['description']),
    reactionsEnabled: _bool(json['reactions_enabled']),
    reactionOptions: StoryChoice.listFrom(json['reaction_options']),
    startsAt: _date(json['starts_at']),
    endsAt: _date(json['ends_at']),
    createdAt: _date(json['created_at']),
    index: _int(json['index']),
    isCompleted: _bool(json['is_completed']),
    isMine: _bool(json['is_mine']),
    views: _int(json['views']),
    items: _mapList(
      json['items'],
    ).map(StoryViewerItem.fromJson).toList(growable: false),
  );

  bool get isEmpty => items.isEmpty;
}

/// پاسخ `resume/`.
class StoryResumePoint {
  final int storyId;
  final int index;
  final bool isCompleted;
  final List<int> itemIds;

  const StoryResumePoint({
    required this.storyId,
    required this.index,
    required this.isCompleted,
    required this.itemIds,
  });

  factory StoryResumePoint.fromJson(Map<String, dynamic> json) =>
      StoryResumePoint(
        storyId: _int(json['story_id']),
        index: _int(json['index']),
        isCompleted: _bool(json['is_completed']),
        itemIds: _intList(json['item_ids']),
      );
}

/// پاسخ نوشتن پیشرفت (`…/view/` و `…/seen/`).
class StoryProgressReport {
  final int storyId;
  final int itemId;
  final bool firstView;
  final int viewCount;
  final int watchDurationMs;
  final int resumeIndex;
  final bool isStoryCompleted;

  const StoryProgressReport({
    required this.storyId,
    required this.itemId,
    required this.firstView,
    required this.viewCount,
    required this.watchDurationMs,
    required this.resumeIndex,
    required this.isStoryCompleted,
  });

  factory StoryProgressReport.fromJson(Map<String, dynamic> json) =>
      StoryProgressReport(
        storyId: _int(json['story_id']),
        itemId: _int(json['item_id']),
        firstView: _bool(json['first_view']),
        viewCount: _int(json['view_count']),
        watchDurationMs: _int(json['watch_duration_ms']),
        resumeIndex: _int(json['resume_index']),
        isStoryCompleted: _bool(json['is_story_completed']),
      );
}

/// پاسخ `…/respond/` — نتیجه را سرور شمرده است.
class StoryRespondResult {
  final bool accepted;
  final bool alreadyResponded;
  final String elementId;
  final String kind;
  final String? myOptionId;
  final bool? isCorrect;
  final String? correctOptionId;
  final StoryPollResults results;

  const StoryRespondResult({
    required this.accepted,
    required this.alreadyResponded,
    required this.elementId,
    required this.kind,
    required this.myOptionId,
    required this.isCorrect,
    required this.correctOptionId,
    required this.results,
  });

  factory StoryRespondResult.fromJson(Map<String, dynamic> json) =>
      StoryRespondResult(
        accepted: _bool(json['accepted']),
        alreadyResponded: _bool(json['already_responded']),
        elementId: _str(json['element_id']),
        kind: _strOrNull(json['kind']) ?? 'POLL',
        myOptionId: _strOrNull(json['my_option_id']),
        isCorrect: json['is_correct'] == null
            ? null
            : _bool(json['is_correct']),
        correctOptionId: _strOrNull(json['correct_option_id']),
        results: StoryPollResults.fromJson(_map(json['results'])),
      );

  StoryInteractionState toInteraction(StoryInteractionState? previous) =>
      StoryInteractionState(
        elementId: elementId,
        kind: kind,
        responded: true,
        myOptionId: myOptionId,
        isCorrect: isCorrect,
        correctOptionId: correctOptionId ?? previous?.correctOptionId,
        results: results,
      );
}

/// پاسخ `…/react/`.
class StoryReactionResult {
  final String elementId;
  final String reactionType;
  final StoryReactionTally counts;

  const StoryReactionResult({
    required this.elementId,
    required this.reactionType,
    required this.counts,
  });

  factory StoryReactionResult.fromJson(Map<String, dynamic> json) =>
      StoryReactionResult(
        elementId: _str(json['element_id']),
        reactionType: _str(json['reaction_type']),
        counts: StoryReactionTally.fromJson(_map(json['counts'])),
      );
}

/// پاسخ `…/cta/` — مقصد را سرور از رکورد می‌خواند.
class StoryCtaClickResult {
  final StoryCtaState state;
  final String event;

  const StoryCtaClickResult({required this.state, required this.event});

  factory StoryCtaClickResult.fromJson(Map<String, dynamic> json) =>
      StoryCtaClickResult(
        state: StoryCtaState.fromJson(json),
        event: _str(json['event']),
      );
}

// ---------------------------------------------------------------------------
//  ادمین: سطرها، اسلایدها، قالب‌ها
// ---------------------------------------------------------------------------

class StoryAdminRow {
  final int id;
  final String title;
  final String description;
  final String? coverUrl;
  final String status;
  final String statusLabel;
  final String effectiveStatus;
  final String effectiveStatusLabel;
  final String audienceType;
  final String audienceLabel;
  final Map<String, dynamic> audienceRules;
  final List<int> roleTargetIds;
  final String scope;
  final String placeName;
  final int centerId;
  final int regionId;
  final int priority;
  final int sortOrder;
  final bool isFeatured;
  final bool isActive;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool reactionsEnabled;
  final int? sourceTemplateId;
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? itemCount;
  final List<StoryItemAdmin> items;
  final String authorName;
  final String? authorAvatar;

  /// بودجهٔ رسانهٔ استوری: چقدر از سقفِ حجم فایل‌ها پر شده است (از جزئیات).
  final int mediaBytesUsed;
  final int mediaBytesLimit;

  const StoryAdminRow({
    required this.id,
    required this.title,
    required this.description,
    required this.coverUrl,
    required this.status,
    required this.statusLabel,
    required this.effectiveStatus,
    required this.effectiveStatusLabel,
    required this.audienceType,
    required this.audienceLabel,
    required this.audienceRules,
    required this.roleTargetIds,
    required this.scope,
    this.placeName = '',
    required this.centerId,
    required this.regionId,
    required this.priority,
    required this.sortOrder,
    required this.isFeatured,
    required this.isActive,
    required this.startsAt,
    required this.endsAt,
    required this.reactionsEnabled,
    required this.sourceTemplateId,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    required this.itemCount,
    required this.items,
    this.authorName = '',
    this.authorAvatar,
    this.mediaBytesUsed = 0,
    this.mediaBytesLimit = 0,
  });

  factory StoryAdminRow.fromJson(Map<String, dynamic> json) => StoryAdminRow(
    id: _int(json['id']),
    title: _str(json['title']),
    description: _str(json['description']),
    coverUrl: MediaUrl.resolve(_strOrNull(json['cover_url'])),
    status: _str(json['status']),
    statusLabel: _str(json['status_label']),
    effectiveStatus: _str(json['effective_status']),
    effectiveStatusLabel:
        _strOrNull(json['effective_status_label']) ??
        _str(json['status_label']),
    audienceType: _str(json['audience_type']),
    audienceLabel: _str(json['audience_label']),
    audienceRules: _map(json['audience_rules']),
    roleTargetIds: _intList(json['role_target_ids']),
    scope: _str(json['scope']),
    placeName: _str(json['place_name']),
    centerId: _int(json['center_id'], -1),
    regionId: _int(json['region_id'], -1),
    priority: _int(json['priority']),
    sortOrder: _int(json['sort_order']),
    isFeatured: _bool(json['is_featured']),
    isActive: json['is_active'] == null || _bool(json['is_active']),
    startsAt: _date(json['starts_at']),
    endsAt: _date(json['ends_at']),
    reactionsEnabled: _bool(json['reactions_enabled']),
    sourceTemplateId: _intOrNull(json['source_template_id']),
    version: _int(json['version'], 1),
    createdAt: _date(json['created_at']),
    updatedAt: _date(json['updated_at']),
    itemCount: _intOrNull(json['item_count']),
    items: _mapList(
      json['items'],
    ).map(StoryItemAdmin.fromJson).toList(growable: false),
    authorName: _str(json['author_name']),
    authorAvatar: MediaUrl.resolve(_strOrNull(json['author_avatar'])),
    mediaBytesUsed: _int(json['media_bytes_used']),
    mediaBytesLimit: _int(json['media_bytes_limit']),
  );

  bool get isArchived => status == StoryStatusValue.archived;

  bool get isPublishedLive =>
      effectiveStatus == StoryStatusValue.published && isActive;

  int get slideCount => itemCount ?? items.length;

  /// همان قفل خوش‌بینانه‌ای که سرور انتظار دارد؛ None یعنی «سرور تازه‌تر است».
  bool isStaleAgainst(int serverVersion) => serverVersion != version;
}

class StoryItemAdmin {
  final int id;
  final int storyId;
  final int storyVersion;
  final String itemType;
  final int order;
  final int durationMs;
  final String transition;
  final bool isActive;
  final String? sourceImageUrl;
  final String? sourceVideoUrl;
  final String? thumbnailUrl;
  final String? renderedMediaUrl;
  final Map<String, dynamic> mediaMeta;

  /// پنجرهٔ این اسلاید داخل فایلِ ویدیو (میلی‌ثانیه از ابتدای فایل).
  final int mediaStartMs;
  final StoryDoc doc;
  final List<String> assetRefs;
  final List<String> pendingUploads;
  final StoryCtaDraft cta;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StoryItemAdmin({
    required this.id,
    required this.storyId,
    required this.storyVersion,
    required this.itemType,
    required this.order,
    required this.durationMs,
    required this.transition,
    required this.isActive,
    required this.sourceImageUrl,
    required this.sourceVideoUrl,
    required this.thumbnailUrl,
    required this.renderedMediaUrl,
    required this.mediaMeta,
    this.mediaStartMs = 0,
    required this.doc,
    required this.assetRefs,
    required this.pendingUploads,
    required this.cta,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StoryItemAdmin.fromJson(Map<String, dynamic> json) {
    final doc = StoryDoc(_map(json['editor_state']));
    final media = _map(json['media_meta']);
    return StoryItemAdmin(
      id: _int(json['id']),
      storyId: _int(json['story_id']),
      storyVersion: _int(json['story_version'], 1),
      itemType: _str(json['item_type']),
      order: _int(json['order'], 1),
      durationMs: _int(json['duration'], 5000),
      transition: _strOrNull(json['transition']) ?? 'NONE',
      isActive: json['is_active'] == null || _bool(json['is_active']),
      sourceImageUrl: MediaUrl.resolve(_strOrNull(json['source_image_url'])),
      sourceVideoUrl: MediaUrl.resolve(_strOrNull(json['source_video_url'])),
      thumbnailUrl: MediaUrl.resolve(_strOrNull(json['thumbnail_url'])),
      renderedMediaUrl: MediaUrl.resolve(
        _strOrNull(json['rendered_media_url']),
      ),
      mediaMeta: media,
      mediaStartMs: _int(json['media_start_ms']),
      doc: doc,
      assetRefs: _strList(json['asset_refs']),
      pendingUploads: _strList(json['pending_uploads']),
      cta: StoryCtaDraft.fromJson(_map(json['cta'])),
      createdAt: _date(json['created_at']),
      updatedAt: _date(json['updated_at']),
    );
  }

  bool get uploadPending => pendingUploads.isNotEmpty;

  static List<StoryItemAdmin> listFrom(Object? value) =>
      _mapList(value).map(StoryItemAdmin.fromJson).toList(growable: false);

  String? get previewUrl =>
      thumbnailUrl ?? renderedMediaUrl ?? sourceImageUrl ?? sourceVideoUrl;

  /// بدنهٔ نوشتن اسلاید — فقط کلیدهایی که `StoryItemWriteSerializer` می‌پذیرد.
  Map<String, dynamic> toWritePayload({bool includeId = true}) => {
    if (includeId) 'id': id,
    'item_type': itemType,
    'order': order,
    'duration': durationMs,
    'media_start_ms': mediaStartMs,
    'transition': transition,
    'is_active': isActive,
    'editor_state': doc.toJson(),
    'cta_label': cta.label,
    'cta_target_type': cta.targetType,
    if (cta.targetId != null) 'cta_target_id': cta.targetId,
    'cta_target_value': cta.targetValue,
  };
}

class StoryCtaDraft {
  final String label;
  final String targetType;
  final int? targetId;
  final String targetValue;
  final String targetTitle;
  final bool targetAvailable;

  const StoryCtaDraft({
    this.label = '',
    this.targetType = '',
    this.targetId,
    this.targetValue = '',
    this.targetTitle = '',
    this.targetAvailable = false,
  });

  factory StoryCtaDraft.fromJson(Map<String, dynamic> json) {
    final target = _map(json['target']);
    return StoryCtaDraft(
      label: _str(json['label']),
      targetType: _strOrNull(json['target_type']) ?? '',
      targetId: _intOrNull(json['target_id']),
      targetValue: _str(json['target_value']),
      targetTitle: _str(target['title']),
      targetAvailable: _bool(target['available']),
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'target_type': targetType,
    'target_id': targetId,
    'target_value': targetValue,
  };
}

class StoryTemplate {
  final int id;
  final String title;
  final String description;
  final String? previewUrl;
  final String? backgroundUrl;
  final StoryDoc doc;
  final String category;
  final String categoryLabel;
  final bool isActive;
  final bool isFeatured;
  final int sortOrder;
  final String scope;
  final String placeName;
  final int centerId;
  final int regionId;
  final int storyCount;
  final DateTime? updatedAt;

  const StoryTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.previewUrl,
    required this.backgroundUrl,
    required this.doc,
    required this.category,
    required this.categoryLabel,
    required this.isActive,
    required this.isFeatured,
    required this.sortOrder,
    required this.scope,
    this.placeName = '',
    required this.centerId,
    required this.regionId,
    required this.storyCount,
    required this.updatedAt,
  });

  factory StoryTemplate.fromJson(Map<String, dynamic> json) => StoryTemplate(
    id: _int(json['id']),
    title: _str(json['title']),
    description: _str(json['description']),
    previewUrl: MediaUrl.resolve(_strOrNull(json['preview_url'])),
    backgroundUrl: MediaUrl.resolve(_strOrNull(json['background_url'])),
    doc: StoryDoc(_map(json['editor_state'])),
    category: _str(json['category']),
    categoryLabel: _strOrNull(json['category_label']) ?? _str(json['category']),
    isActive: json['is_active'] == null || _bool(json['is_active']),
    isFeatured: _bool(json['is_featured']),
    sortOrder: _int(json['sort_order']),
    scope: _str(json['scope']),
    placeName: _str(json['place_name']),
    centerId: _int(json['center_id'], -1),
    regionId: _int(json['region_id'], -1),
    storyCount: _int(json['story_count']),
    updatedAt: _date(json['updated_at']),
  );

  static List<StoryTemplate> listFrom(Object? value) =>
      _mapList(value).map(StoryTemplate.fromJson).toList(growable: false);
}

/// پاسخ `uploads/` — `asset_id` همان چیزی است که در لایه گذاشته می‌شود.
class UploadedStoryAsset {
  final String assetId;
  final String? url;
  final String? thumbnailUrl;
  final String mediaType;
  final Map<String, dynamic> meta;

  const UploadedStoryAsset({
    required this.assetId,
    required this.url,
    required this.thumbnailUrl,
    required this.mediaType,
    required this.meta,
  });

  factory UploadedStoryAsset.fromJson(Map<String, dynamic> json) =>
      UploadedStoryAsset(
        assetId: _str(json['asset_id']),
        url: MediaUrl.resolve(_strOrNull(json['url'])),
        thumbnailUrl: MediaUrl.resolve(_strOrNull(json['thumbnail_url'])),
        mediaType: _str(json['media_type']),
        meta: _map(json['meta']),
      );

  int? get durationMs => _intOrNull(meta['duration_ms']);
}

// ---------------------------------------------------------------------------
//  واژگان فرم (meta/)
// ---------------------------------------------------------------------------

class StoryAudienceRuleField {
  final String key;
  final String label;
  final String kind;
  final List<StoryChoice> options;
  final String helpText;

  const StoryAudienceRuleField({
    required this.key,
    required this.label,
    required this.kind,
    required this.options,
    required this.helpText,
  });

  factory StoryAudienceRuleField.fromJson(Map<String, dynamic> json) =>
      StoryAudienceRuleField(
        key: _str(json['key']),
        label: _str(json['label']),
        kind: _str(json['kind']),
        options: StoryChoice.listFrom(json['options']),
        helpText: _str(json['help_text']),
      );

  bool get isMultiSelect =>
      kind == 'multi' || kind == 'multi_choice' || kind == 'choice_list';

  bool get isNumber => kind == 'int' || kind == 'number';
}

class StoryCtaTargetKind {
  final String value;
  final String label;
  final bool needsId;

  const StoryCtaTargetKind({
    required this.value,
    required this.label,
    required this.needsId,
  });

  factory StoryCtaTargetKind.fromJson(Map<String, dynamic> json) =>
      StoryCtaTargetKind(
        value: _str(json['value']),
        label: _str(json['label']),
        needsId: _bool(json['needs_id']),
      );
}

class StoryLimits {
  final int maxItems;
  final int maxLayers;
  final int defaultDurationMs;
  final int maxImageBytes;
  final int maxVideoBytes;
  final int minImageEdge;

  /// اندازهٔ هر اسلایدِ ویدیویی؛ ادیتورِ ساده ویدیوی بلندتر را به همین
  /// اندازه می‌شکند (همان یک فایل، هر اسلاید از پنجرهٔ خودش).
  final int videoPartMs;

  /// سقفِ مدتِ هر فایلِ ویدیو، *پیش* از برش به اسلایدها.
  final int maxVideoDurationMs;

  /// سقفِ حجمِ کل فایل‌های یک استوری (بایت).
  final int maxStoryMediaBytes;

  const StoryLimits({
    this.maxItems = 20,
    this.maxLayers = 12,
    this.defaultDurationMs = 5000,
    this.maxImageBytes = 8388608,
    this.maxVideoBytes = 67108864,
    this.minImageEdge = 240,
    this.videoPartMs = 30000,
    this.maxVideoDurationMs = 300000,
    this.maxStoryMediaBytes = 31457280,
  });

  factory StoryLimits.fromJson(Map<String, dynamic> json) => StoryLimits(
    maxItems: _int(json['max_items'], 20),
    maxLayers: _int(json['max_layers'], 12),
    defaultDurationMs: _int(json['default_duration_ms'], 5000),
    maxImageBytes: _int(json['max_image_upload_bytes'], 8388608),
    maxVideoBytes: _int(json['max_video_upload_bytes'], 67108864),
    minImageEdge: _int(json['min_image_edge'], 240),
    videoPartMs: _int(json['video_part_ms'], 30000),
    maxVideoDurationMs: _int(json['max_video_duration_ms'], 300000),
    maxStoryMediaBytes: _int(json['max_story_media_bytes'], 31457280),
  );
}

/// یک دستهٔ مشخصه: `{view, add, edit, delete, …}`.
class StoryCapability {
  final Map<String, bool> actions;

  const StoryCapability(this.actions);

  bool can(String action) => actions[action] == true;

  bool get canView => can('view');

  bool get canAdd => can('add');

  bool get canEdit => can('edit');

  bool get canDelete => can('delete');
}

/// پاسخ `meta/` — تنها منبع واژگان فرم‌ها (انتخاب، نه تایپ).
class StoryMeta {
  final int schemaVersion;
  final int canvasWidth;
  final int canvasHeight;
  final String aspect;
  final StoryLimits limits;
  final List<StoryChoice> statuses;
  final List<StoryChoice> scopes;
  final List<StoryChoice> audienceTypes;
  final List<StoryAudienceRuleField> audienceRules;
  final List<StoryChoice> itemTypes;
  final List<StoryChoice> layerTypes;
  final List<StoryChoice> transitions;
  final List<StoryChoice> reactions;
  final List<StoryChoice> interactionKinds;
  final List<StoryChoice> templateCategories;
  final List<StoryCtaTargetKind> ctaTargets;
  final StoryCapability story;
  final StoryCapability analytics;
  final StoryCapability template;

  const StoryMeta({
    required this.schemaVersion,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.aspect,
    required this.limits,
    required this.statuses,
    required this.scopes,
    required this.audienceTypes,
    required this.audienceRules,
    required this.itemTypes,
    required this.layerTypes,
    required this.transitions,
    required this.reactions,
    required this.interactionKinds,
    required this.templateCategories,
    required this.ctaTargets,
    required this.story,
    required this.analytics,
    required this.template,
  });

  factory StoryMeta.fromJson(Map<String, dynamic> json) {
    final capabilities = _map(json['capabilities']);
    final canvas = _map(json['canvas']);
    return StoryMeta(
      schemaVersion: _int(json['schema_version'], 1),
      canvasWidth: _int(canvas['width'], 1080),
      canvasHeight: _int(canvas['height'], 1920),
      aspect: _strOrNull(canvas['aspect']) ?? '9:16',
      limits: StoryLimits.fromJson(_map(json['limits'])),
      statuses: StoryChoice.listFrom(json['statuses']),
      scopes: StoryChoice.listFrom(json['scopes']),
      audienceTypes: StoryChoice.listFrom(json['audience_types']),
      audienceRules: _mapList(
        json['audience_rules'],
      ).map(StoryAudienceRuleField.fromJson).toList(growable: false),
      itemTypes: StoryChoice.listFrom(json['item_types']),
      layerTypes: StoryChoice.listFrom(json['layer_types']),
      transitions: StoryChoice.listFrom(json['transitions']),
      reactions: StoryChoice.listFrom(json['reactions']),
      interactionKinds: StoryChoice.listFrom(json['interaction_kinds']),
      templateCategories: StoryChoice.listFrom(json['template_categories']),
      ctaTargets: _mapList(
        json['cta_targets'],
      ).map(StoryCtaTargetKind.fromJson).toList(growable: false),
      story: StoryCapability(
        _map(capabilities['story']).map((k, v) => MapEntry(k, _bool(v))),
      ),
      analytics: StoryCapability(
        _map(capabilities['analytics']).map((k, v) => MapEntry(k, _bool(v))),
      ),
      template: StoryCapability(
        _map(capabilities['template']).map((k, v) => MapEntry(k, _bool(v))),
      ),
    );
  }

  String labelFor(
    List<StoryChoice> choices,
    String value, {
    String fallback = '',
  }) {
    for (final choice in choices) {
      if (choice.value == value) return choice.label;
    }
    return fallback.isEmpty ? value : fallback;
  }

  StoryCtaTargetKind? ctaTargetOf(String value) {
    for (final target in ctaTargets) {
      if (target.value == value) return target;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
//  تحلیل
// ---------------------------------------------------------------------------

class StoryAnalyticsOverview {
  final int windowDays;
  final int stories;
  final int reach;
  final int views;
  final int completions;
  final double completionRate;
  final int ctaClicks;
  final int reactions;
  final List<StoryLeaderboardRow> topStories;

  const StoryAnalyticsOverview({
    required this.windowDays,
    required this.stories,
    required this.reach,
    required this.views,
    required this.completions,
    required this.completionRate,
    required this.ctaClicks,
    this.reactions = 0,
    required this.topStories,
  });

  factory StoryAnalyticsOverview.fromJson(Map<String, dynamic> json) =>
      StoryAnalyticsOverview(
        windowDays: _int(json['window_days'], 30),
        stories: _int(json['stories']),
        reach: _int(json['reach']),
        views: _int(json['views']),
        completions: _int(json['completions']),
        completionRate: _double(json['completion_rate']),
        ctaClicks: _int(json['cta_clicks']),
        reactions: _int(json['reactions'] ?? json['likes']),
        topStories: _mapList(
          json['top_stories'],
        ).map(StoryLeaderboardRow.fromJson).toList(growable: false),
      );
}

class StoryLeaderboardRow {
  final int storyId;
  final String title;
  final int views;
  final int viewers;

  const StoryLeaderboardRow({
    required this.storyId,
    required this.title,
    required this.views,
    required this.viewers,
  });

  factory StoryLeaderboardRow.fromJson(Map<String, dynamic> json) =>
      StoryLeaderboardRow(
        storyId: _int(json['story_id']),
        title: _str(json['title']),
        views: _int(json['views']),
        viewers: _int(json['viewers']),
      );
}

class StoryAnalyticsRow {
  final int storyId;
  final String title;
  final String status;
  final String effectiveStatus;
  final String scope;
  final int reach;
  final int views;
  final int completions;
  final double completionRate;
  final int ctaClicks;

  const StoryAnalyticsRow({
    required this.storyId,
    required this.title,
    required this.status,
    required this.effectiveStatus,
    required this.scope,
    required this.reach,
    required this.views,
    required this.completions,
    required this.completionRate,
    required this.ctaClicks,
  });

  factory StoryAnalyticsRow.fromJson(Map<String, dynamic> json) =>
      StoryAnalyticsRow(
        storyId: _int(json['story_id']),
        title: _str(json['title']),
        status: _str(json['status']),
        effectiveStatus: _str(json['effective_status']),
        scope: _str(json['scope']),
        reach: _int(json['reach']),
        views: _int(json['views']),
        completions: _int(json['completions']),
        completionRate: _double(json['completion_rate']),
        ctaClicks: _int(json['cta_clicks']),
      );

  static List<StoryAnalyticsRow> listFrom(Object? value) =>
      _mapList(value).map(StoryAnalyticsRow.fromJson).toList(growable: false);
}

class StoryFunnelRow {
  final int itemId;
  final int order;
  final String itemType;
  final int viewers;
  final int completed;
  final double completionRate;
  final int dropOff;
  final int ctaClicks;

  const StoryFunnelRow({
    required this.itemId,
    required this.order,
    required this.itemType,
    required this.viewers,
    required this.completed,
    required this.completionRate,
    required this.dropOff,
    required this.ctaClicks,
  });

  factory StoryFunnelRow.fromJson(Map<String, dynamic> json) => StoryFunnelRow(
    itemId: _int(json['item_id']),
    order: _int(json['order']),
    itemType: _str(json['item_type']),
    viewers: _int(json['viewers']),
    completed: _int(json['completed']),
    completionRate: _double(json['completion_rate']),
    dropOff: _int(json['drop_off']),
    ctaClicks: _int(json['cta_clicks']),
  );
}

class StoryInteractionStat {
  final int itemId;
  final String elementId;
  final String kind;
  final int total;
  final int? correct;
  final List<StoryInteractionOptionStat> options;

  const StoryInteractionStat({
    required this.itemId,
    required this.elementId,
    required this.kind,
    required this.total,
    required this.correct,
    required this.options,
  });

  factory StoryInteractionStat.fromJson(Map<String, dynamic> json) =>
      StoryInteractionStat(
        itemId: _int(json['item_id']),
        elementId: _str(json['element_id']),
        kind: _str(json['kind']),
        total: _int(json['total']),
        correct: _intOrNull(json['correct']),
        options: _mapList(
          json['options'],
        ).map(StoryInteractionOptionStat.fromJson).toList(growable: false),
      );

  bool get isQuiz => kind == 'QUIZ';
}

class StoryInteractionOptionStat {
  final String id;
  final int count;
  final double percent;

  const StoryInteractionOptionStat({
    required this.id,
    required this.count,
    required this.percent,
  });

  factory StoryInteractionOptionStat.fromJson(Map<String, dynamic> json) =>
      StoryInteractionOptionStat(
        id: _str(json['id']),
        count: _int(json['count']),
        percent: _double(json['percent']),
      );
}

class StoryAnalyticsDetail {
  final int storyId;
  final String title;
  final String status;
  final String effectiveStatus;
  final String scope;
  final String audienceType;
  final int windowDays;
  final int reach;
  final int views;
  final int completions;
  final double completionRate;
  final double watchSeconds;
  final int dropOff;
  final int ctaClicks;
  final double ctaRate;
  final int reactions;
  final int respondents;
  final List<StoryFunnelRow> items;
  final List<StoryInteractionStat> interactions;
  final Map<String, int> reactionsByType;

  const StoryAnalyticsDetail({
    required this.storyId,
    required this.title,
    required this.status,
    required this.effectiveStatus,
    required this.scope,
    required this.audienceType,
    required this.windowDays,
    required this.reach,
    required this.views,
    required this.completions,
    required this.completionRate,
    required this.watchSeconds,
    required this.dropOff,
    required this.ctaClicks,
    required this.ctaRate,
    required this.reactions,
    required this.respondents,
    required this.items,
    required this.interactions,
    required this.reactionsByType,
  });

  factory StoryAnalyticsDetail.fromJson(Map<String, dynamic> json) =>
      StoryAnalyticsDetail(
        storyId: _int(json['story_id']),
        title: _str(json['title']),
        status: _str(json['status']),
        effectiveStatus: _str(json['effective_status']),
        scope: _str(json['scope']),
        audienceType: _str(json['audience_type']),
        windowDays: _int(json['window_days'], 30),
        reach: _int(json['reach']),
        views: _int(json['views']),
        completions: _int(json['completions']),
        completionRate: _double(json['completion_rate']),
        watchSeconds: _double(json['watch_seconds']),
        dropOff: _int(json['drop_off']),
        ctaClicks: _int(json['cta_clicks']),
        ctaRate: _double(json['cta_rate']),
        reactions: _int(json['reactions']),
        respondents: _int(json['respondents']),
        items: _mapList(
          json['items'],
        ).map(StoryFunnelRow.fromJson).toList(growable: false),
        interactions: _mapList(
          json['interactions'],
        ).map(StoryInteractionStat.fromJson).toList(growable: false),
        reactionsByType: {
          for (final row in _mapList(json['reactions_by_type']))
            _str(row['type']): _int(row['count']),
        },
      );
}

class StoryViewerList {
  final int storyId;
  final String mode;
  final List<StoryViewerRow> results;
  final int count;
  final int total;
  final int audienceSize;
  final int completedCount;

  const StoryViewerList({
    required this.storyId,
    required this.mode,
    required this.results,
    required this.count,
    required this.total,
    required this.audienceSize,
    required this.completedCount,
  });

  factory StoryViewerList.fromJson(Map<String, dynamic> json) =>
      StoryViewerList(
        storyId: _int(json['story_id']),
        mode: _strOrNull(json['mode']) ?? 'seen',
        results: _mapList(
          json['results'],
        ).map(StoryViewerRow.fromJson).toList(growable: false),
        count: _int(json['count']),
        total: _int(json['total']),
        audienceSize: _int(json['audience_size']),
        completedCount: _int(json['completed_count']),
      );

  bool get isUnseen => mode == 'unseen';
}

class StoryViewerRow {
  final String viewerType;
  final String viewerTypeLabel;
  final int viewerId;
  final String name;
  final String? avatar;
  final bool isCompleted;
  final DateTime? lastViewedAt;
  final int? lastItemId;

  const StoryViewerRow({
    required this.viewerType,
    required this.viewerTypeLabel,
    required this.viewerId,
    required this.name,
    this.avatar,
    required this.isCompleted,
    required this.lastViewedAt,
    required this.lastItemId,
  });

  factory StoryViewerRow.fromJson(Map<String, dynamic> json) => StoryViewerRow(
    viewerType: _str(json['viewer_type']),
    viewerTypeLabel:
        _strOrNull(json['viewer_type_label']) ?? _str(json['viewer_type']),
    viewerId: _int(json['viewer_id']),
    name: _str(json['name']),
    avatar: MediaUrl.resolve(_strOrNull(json['avatar'])),
    isCompleted: _bool(json['is_completed']),
    lastViewedAt: _date(json['last_viewed_at']),
    lastItemId: _intOrNull(json['last_item_id']),
  );

  bool get customerScope => viewerType == 'CUSTOMER';
}

/// پاسخ `publish-check/` — همان فهرستی که دکمهٔ انتشار گیت می‌کند.
class StoryPublishCheck {
  final int storyId;
  final String status;
  final String effectiveStatus;
  final bool publishable;
  final List<String> blockers;

  const StoryPublishCheck({
    required this.storyId,
    required this.status,
    required this.effectiveStatus,
    required this.publishable,
    required this.blockers,
  });

  factory StoryPublishCheck.fromJson(Map<String, dynamic> json) =>
      StoryPublishCheck(
        storyId: _int(json['story_id']),
        status: _str(json['status']),
        effectiveStatus: _str(json['effective_status']),
        publishable: _bool(json['publishable']),
        blockers: _strList(json['blockers']),
      );
}

/// بدنهٔ نوشتن استوری — `null` یعنی «این کلید ارسال نشود». ادیتور با همین
/// چیزِ خالی ذخیرهٔ خودکار می‌کند و فرم ادمین با آن فقط تغییرات را می‌فرستد.
class StoryWritePayload {
  final String? title;
  final String? description;
  final String? audienceType;
  final Map<String, dynamic>? audienceRules;
  final List<int>? roleTargetIds;
  final int? priority;
  final int? sortOrder;
  final bool? isFeatured;
  final bool? isActive;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool? reactionsEnabled;
  final int? sourceTemplateId;
  final int? version;
  final int? centerId;
  final int? regionId;

  const StoryWritePayload({
    this.title,
    this.description,
    this.audienceType,
    this.audienceRules,
    this.roleTargetIds,
    this.priority,
    this.sortOrder,
    this.isFeatured,
    this.isActive,
    this.startsAt,
    this.endsAt,
    this.reactionsEnabled,
    this.sourceTemplateId,
    this.version,
    this.centerId,
    this.regionId,
  });

  bool get isEmpty => toJson().isEmpty;

  Map<String, dynamic> toJson() => {
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (audienceType != null) 'audience_type': audienceType,
    if (audienceRules != null) 'audience_rules': audienceRules,
    if (roleTargetIds != null) 'role_target_ids': roleTargetIds,
    if (priority != null) 'priority': priority,
    if (sortOrder != null) 'sort_order': sortOrder,
    if (isFeatured != null) 'is_featured': isFeatured,
    if (isActive != null) 'is_active': isActive,
    if (startsAt != null) 'starts_at': startsAt!.toUtc().toIso8601String(),
    if (endsAt != null) 'ends_at': endsAt!.toUtc().toIso8601String(),
    if (reactionsEnabled != null) 'reactions_enabled': reactionsEnabled,
    if (sourceTemplateId != null) 'source_template_id': sourceTemplateId,
    if (version != null) 'version': version,
    if (centerId != null) 'center_id': centerId,
    if (regionId != null) 'region_id': regionId,
  };
}

// ---------------------------------------------------------------------------
//  کمک‌های مشترک
// ---------------------------------------------------------------------------

List<String> _strList(Object? value) => value is List
    ? value
          .map((row) => _strOrNull(row) ?? '')
          .where((row) => row.isNotEmpty)
          .toList(growable: false)
    : const [];
