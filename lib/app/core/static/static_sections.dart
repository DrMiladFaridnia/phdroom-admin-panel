// lib/app/core/static/static_sections.dart
//
// آینه‌ی کلایندی رجیستری «بخش‌های محتوای ثابت» — منبع حقیقت بک‌اند است:
//   GET /api/blog/posts/static-sections/  →  { pages: [ { id, title, icon, sections: [...] } ] }
//
// این فایل فقط «نوع ارائه» (ContentPresentationType) و مدل‌های نتیجه‌ی API را
// تعریف می‌کند — خودِ رجیستری از بک‌اند می‌آید تا بین دو طرف drift نیفتد
// (قانون #۱۴: registry برای presentation است و جدول جدید نمی‌سازد).

import 'package:smart_admin_app/shared/blog/models/blog_models.dart';

/// نوع ارائه محتوا — تعیین‌کننده این که فرم ویرایش هر بخش چه فیلدهایی نشان دهد.
enum ContentPresentationType {
  text,       // متن ساده: عنوان + متن
  richText,   // متن غنی: عنوان + ویرایشگر HTML
  image,      // تصویر: تصویر + متن جایگزین
  imageTrio,  // مجموعه ۳ تصویر
  banner,     // بنر: تصویر + عنوان + توضیح + دکمه + لینک
  hero,       // بخش اصلی: عنوان + زیرعنوان + توضیح + تصویر + دکمه
  faq,        // سوال و پاسخ (تکرارشونده)
  cards,      // مجموعه کارت: هر خط «عنوان|توضیح»
  link;       // لینک

  static ContentPresentationType fromString(String? value) {
    switch (value) {
      case 'text':
        return ContentPresentationType.text;
      case 'rich_text':
        return ContentPresentationType.richText;
      case 'image':
        return ContentPresentationType.image;
      case 'image_trio':
        return ContentPresentationType.imageTrio;
      case 'banner':
        return ContentPresentationType.banner;
      case 'hero':
        return ContentPresentationType.hero;
      case 'faq':
        return ContentPresentationType.faq;
      case 'cards':
        return ContentPresentationType.cards;
      case 'link':
        return ContentPresentationType.link;
      default:
        return ContentPresentationType.richText;
    }
  }

  /// برچسب فارسی نوع ارائه (قانون #۶۵)
  String get label {
    switch (this) {
      case ContentPresentationType.text:
        return 'متن';
      case ContentPresentationType.richText:
        return 'متن غنی';
      case ContentPresentationType.image:
        return 'تصویر';
      case ContentPresentationType.imageTrio:
        return 'مجموعه ۳ تصویر';
      case ContentPresentationType.banner:
        return 'بنر';
      case ContentPresentationType.hero:
        return 'بخش اصلی';
      case ContentPresentationType.faq:
        return 'سوال و پاسخ';
      case ContentPresentationType.cards:
        return 'مجموعه کارت';
      case ContentPresentationType.link:
        return 'لینک';
    }
  }

  /// آیا این نوع محتوا چند آیتم تکرارشونده دارد؟
  bool get isRepeatable =>
      this == ContentPresentationType.faq || this == ContentPresentationType.cards;

  /// آیا فیلدهای «عنوان دکمه / لینک دکمه» را نشان دهیم؟
  bool get needsCta =>
      this == ContentPresentationType.banner || this == ContentPresentationType.hero;
}

/// یک ستون از ردیف یک بخش «مجموعه کارت» (رجیستری بک‌اند اعلام می‌کند).
///
/// ستون تصویر (`isImage`) در فرم مدیریت با **انتخاب فایل و آپلود** پر می‌شود،
/// نه با تایپ لینک؛ و صفحات مشتری همان ستون را به‌عنوان تصویر می‌خوانند.
class StaticRowField {
  final String label;
  final bool isImage;

  const StaticRowField({required this.label, this.isImage = false});

  factory StaticRowField.fromJson(Map<String, dynamic> json) => StaticRowField(
    label: json['label']?.toString().trim() ?? '',
    isImage: json['kind']?.toString().trim() == 'image',
  );
}

/// یک بخش محتوای ثابت در یک صفحه (مثل «تصاویر بالای صفحه دوره‌ها»).
class StaticSection {
  final String key;        // پشت صحنه — مدیر آن را تایپ نمی‌کند (قانون #۵۷)
  final String title;      // عنوان فارسی نمایش‌به مدیر
  final ContentPresentationType type;
  final String category;   // دسته بلاگ — خودکار ست می‌شود (قانون #۵۶)
  final String description;
  final bool repeatable;
  final bool needsCta;
  final bool protected;
  final int maxImages;

  /// سقف تعداد ردیف کارت (۰ = بدون سقف). از رجیستری بک‌اند می‌آید.
  final int maxItems;

  /// ستون‌های هر ردیف برای بخش‌های «مجموعه کارت» (از رجیستری بک‌اند).
  /// خالی یعنی بخش کارت‌محور نیست و ستون اعلام‌شده‌ای ندارد.
  final List<StaticRowField> rowFields;

  /// محتوای فعلی این بخش (resolve scope در بک‌اند) یا null
  final BlogPost? post;

  /// ردیف قابل‌ویرایش همین محدوده (پیش‌نویس هم حساب می‌شود) یا null.
  /// اگر پر باشد، مدیر دارد نسخهٔ اختصاصی مرکز/منطقه خود را می‌بیند.
  final BlogPost? overridePost;

  /// true یعنی محتوای `post` پیش‌فرض سراسری است (نسخهٔ این مرکز نیست)؛
  /// در این حالت ذخیرهٔ ویرایش، یک نسخهٔ اختصاصی می‌سازد (copy-on-edit).
  final bool isDefault;

  const StaticSection({
    required this.key,
    required this.title,
    required this.type,
    required this.category,
    required this.description,
    required this.repeatable,
    required this.needsCta,
    required this.protected,
    required this.maxImages,
    this.maxItems = 0,
    this.rowFields = const [],
    this.post,
    this.overridePost,
    this.isDefault = true,
  });

  factory StaticSection.fromJson(Map<String, dynamic> json) {
    final post = json['post'] is Map
        ? BlogPost.fromJson(Map<String, dynamic>.from(json['post'] as Map))
        : null;
    return StaticSection(
      key: json['key']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: ContentPresentationType.fromString(json['type']?.toString()),
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      repeatable: json['repeatable'] is bool ? json['repeatable'] as bool : false,
      needsCta: json['needs_cta'] is bool ? json['needs_cta'] as bool : false,
      protected: json['protected'] is bool ? json['protected'] as bool : false,
      maxImages: _toInt(json['max_images']) ?? 1,
      maxItems: _toInt(json['max_items']) ?? 0,
      rowFields: (json['row_fields'] as List? ?? const [])
          .map((e) => StaticRowField.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      post: post,
      overridePost: json['override'] is Map
          ? BlogPost.fromJson(Map<String, dynamic>.from(json['override'] as Map))
          : null,
      isDefault: json['is_default'] is bool
          ? json['is_default'] as bool
          : (post == null || post.scopeKind == 'global'),
    );
  }

  StaticSection copyWithPost(BlogPost? post) {
    return StaticSection(
      key: key,
      title: title,
      type: type,
      category: category,
      description: description,
      repeatable: repeatable,
      needsCta: needsCta,
      protected: protected,
      maxImages: maxImages,
      maxItems: maxItems,
      rowFields: rowFields,
      post: post,
      overridePost: overridePost,
      isDefault: isDefault,
    );
  }

  /// آیا فعلاً محتوایی برای این بخش وجود دارد؟
  bool get hasContent => post != null;

  /// شمارهٔ ستون تصویری ردیف (−1 = این بخش ستون تصویر ندارد).
  int get imageFieldIndex {
    for (var i = 0; i < rowFields.length; i++) {
      if (rowFields[i].isImage) return i;
    }
    return -1;
  }

  /// برچسب فارسی ستون‌های متنی ردیف (به همان ترتیب ذخیره در body).
  List<String> get textFieldLabels =>
      [for (final f in rowFields) if (!f.isImage) f.label];

  /// ردیفی که فرم ویرایش باید رویش بنشیند: نسخهٔ خودِ همین محدوده اگر
  /// باشد، وگرنه همان محتوای نمایش‌داده‌شده (که ذخیره‌اش نسخه می‌سازد).
  BlogPost? get editablePost => overridePost ?? post;

  /// آیا این بخش برای محدودهٔ فعلی هنوز نسخهٔ اختصاصی ندارد؟
  bool get needsOwnCopy => overridePost == null;
}

/// یک صفحه با بخش‌های محتوای قابل‌مدیریت (قانون #۱۸: مدیریت مبتنی بر صفحه).
class StaticPage {
  final String id;
  final String title;
  final String icon;
  final List<StaticSection> sections;
  final int sectionCount;

  const StaticPage({
    required this.id,
    required this.title,
    required this.icon,
    required this.sections,
    this.sectionCount = 0,
  });

  factory StaticPage.fromJson(Map<String, dynamic> json) {
    final sections = (json['sections'] as List? ?? const [])
        .map((e) => StaticSection.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final counted = json['section_count'];
    return StaticPage(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      icon: json['icon']?.toString() ?? '',
      sections: sections,
      sectionCount: counted is num ? counted.toInt() : sections.length,
    );
  }
}

/// محدوده‌ای که بک‌اند رجیستری را برایش resolve کرده است:
///   GET /static-sections/ → data.scope = { kind, label, center_id, region_id, can_write }
///
/// دامنهٔ نوشتن را سرور تعیین می‌کند (ق trust همان scoped قیمت‌ها)؛ کلاینت
/// فقط نمایش می‌دهد و دکمهٔ «ساخت نسخه» را بر اساس آن روشن می‌کند.
class StaticScopeInfo {
  final String kind; // global | region | center | none
  final String label;
  final int centerId;
  final int regionId;
  final bool canWrite;

  const StaticScopeInfo({
    this.kind = 'global',
    this.label = 'سراسری',
    this.centerId = -1,
    this.regionId = -1,
    this.canWrite = true,
  });

  factory StaticScopeInfo.fromJson(dynamic json) {
    if (json is! Map) return const StaticScopeInfo();
    final label = json['label']?.toString().trim() ?? '';
    return StaticScopeInfo(
      kind: json['kind']?.toString() ?? 'global',
      label: label.isEmpty ? 'سراسری' : label,
      centerId: _toInt(json['center_id']) ?? -1,
      regionId: _toInt(json['region_id']) ?? -1,
      canWrite: json['can_write'] is bool ? json['can_write'] as bool : true,
    );
  }

  /// مدیر روی دامنهٔ سراسری است (پیش‌فرض‌ها را می‌بیند و می‌سازد).
  bool get isGlobal => kind == 'global';
}

int? _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}
