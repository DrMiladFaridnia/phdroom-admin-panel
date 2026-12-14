// lib/app/models/course/course_models.dart
//
// مدل‌های ماژول دوره‌ها (LMS) — هم‌راستا با بک‌اند Django (course/api/serializers/)
// پارس دستی JSON مطابق سبک blog_models.dart پروژه (بدون codegen).
//
// Contract بک‌اند:
//   - پاکت استاندارد {success, status_code, message, data, errors} توسط
//     ResponseInterceptor باز می‌شود؛ سرویس‌ها data را می‌بینند.
//   - pagination: {results, count, total_pages, current_page, has_next, has_previous}
//   - مبالغ Decimal به‌صورت رشته می‌آیند (مثلاً "500000").

import 'package:smart_admin_app/shared/course/models/static_course_types.dart';

// ============================================================
// 🏷 CourseType — فیلد type کلید فنی نوع دوره است (online/offline/...)
// ============================================================

class CourseType {
  final int id;
  final String title;
  final String code;
  final String type;
  final bool isActive;
  final int sortOrder;

  const CourseType({
    required this.id,
    required this.title,
    required this.code,
    required this.type,
    this.isActive = true,
    this.sortOrder = 0,
  });

  factory CourseType.fromJson(Map<String, dynamic> json) {
    return CourseType(
      id: _toInt(json['id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      isActive: _toBool(json['is_active'] ?? true),
      sortOrder: _toInt(json['sort_order']) ?? 0,
    );
  }
}

// ============================================================
// 📂 CourseCategory — سلسله‌مراتبی (children بازگشتی)
// ============================================================

class CourseCategory {
  final int id;
  final String title;
  final String slug;
  final int? parent;
  final String? parentTitle;
  final String? icon;
  final int sortOrder;
  final bool isActive;
  final List<CourseCategory> children;

  /// تعداد دورهٔ منتشرشده در این دسته + زیردسته‌ها (از API، فیلد courses_count).
  final int coursesCount;

  const CourseCategory({
    required this.id,
    required this.title,
    required this.slug,
    this.parent,
    this.parentTitle,
    this.icon,
    this.sortOrder = 0,
    this.isActive = true,
    this.children = const [],
    this.coursesCount = 0,
  });

  factory CourseCategory.fromJson(Map<String, dynamic> json) {
    return CourseCategory(
      id: _toInt(json['id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      parent: _toInt(json['parent']),
      parentTitle: json['parent_title']?.toString(),
      icon: json['icon']?.toString(),
      sortOrder: _toInt(json['sort_order']) ?? 0,
      isActive: _toBool(json['is_active']),
      children: _toList(json['children'], CourseCategory.fromJson),
      coursesCount: _toInt(json['courses_count']) ?? 0,
    );
  }

  /// همه idهای این نود و زیردرختش (برای فیلتر deep)
  List<int> selfAndDescendantIds() => [
        id,
        ...children.expand((c) => c.selfAndDescendantIds()),
      ];
}

// ============================================================
// 🏷 CourseTag
// ============================================================

class CourseTag {
  final int id;
  final String name;
  final String slug;
  final bool isActive;

  const CourseTag({
    required this.id,
    required this.name,
    required this.slug,
    this.isActive = true,
  });

  factory CourseTag.fromJson(Map<String, dynamic> json) {
    return CourseTag(
      id: _toInt(json['id']) ?? 0,
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      isActive: _toBool(json['is_active']),
    );
  }
}

// ============================================================
// 👨‍🏫 CourseInstructor
// ============================================================

class CourseInstructor {
  final int id;
  final int? course;
  final int? user;
  final String? username;
  final String? fullName;
  final String role; // primary / assistant / guest
  final int sortOrder;

  const CourseInstructor({
    required this.id,
    this.course,
    this.user,
    this.username,
    this.fullName,
    this.role = 'assistant',
    this.sortOrder = 0,
  });

  factory CourseInstructor.fromJson(Map<String, dynamic> json) {
    return CourseInstructor(
      id: _toInt(json['id']) ?? 0,
      course: _toInt(json['course']),
      user: _toInt(json['user']),
      username: json['username']?.toString(),
      fullName: json['full_name']?.toString(),
      role: (json['role'] ?? 'assistant').toString(),
      sortOrder: _toInt(json['sort_order']) ?? 0,
    );
  }

  String get displayRole {
    switch (role) {
      case 'primary':
        return 'مدرس اصلی';
      case 'guest':
        return 'مدرس مهمان';
      default:
        return 'دستیار';
    }
  }
}

// ============================================================
// 📎 CourseFile — فایل سرفصل و فایل عمومی دوره (ساختار یکسان)
// ============================================================

class CourseFile {
  final int id;
  final int? syllabus;
  final int? courseId;
  final String title;
  final String? file;
  final String? fileUrl;
  final String fileType; // pdf/image/audio/video/document/archive/other
  final String? mimeType;
  final int fileSize;
  final int? duration; // ثانیه — فقط audio/video
  final String? description;
  final bool isDownloadable;
  final bool isPreview;
  final int sortOrder;

  const CourseFile({
    required this.id,
    this.syllabus,
    this.courseId,
    required this.title,
    this.file,
    this.fileUrl,
    this.fileType = 'other',
    this.mimeType,
    this.fileSize = 0,
    this.duration,
    this.description,
    this.isDownloadable = false,
    this.isPreview = false,
    this.sortOrder = 0,
  });

  factory CourseFile.fromJson(Map<String, dynamic> json) {
    return CourseFile(
      id: _toInt(json['id']) ?? 0,
      syllabus: _toInt(json['syllabus']),
      courseId: _toInt(json['course_id']),
      title: (json['title'] ?? '').toString(),
      file: json['file']?.toString(),
      fileUrl: json['file_url']?.toString(),
      fileType: (json['file_type'] ?? 'other').toString(),
      mimeType: json['mime_type']?.toString(),
      fileSize: _toInt(json['file_size']) ?? 0,
      duration: _toInt(json['duration']),
      description: json['description']?.toString(),
      isDownloadable: _toBool(json['is_downloadable']),
      isPreview: _toBool(json['is_preview']),
      sortOrder: _toInt(json['sort_order']) ?? 0,
    );
  }

  bool get isVideo => fileType == 'video';
  bool get isAudio => fileType == 'audio';

  /// حجم خوانا (KB/MB) — اعداد لاتین؛ تبدیل به فارسی با `.toPersianNumber` در UI
  String? get fileSizeText {
    if (fileSize <= 0) return null;
    if (fileSize >= 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / 1024).toStringAsFixed(0)} KB';
  }

  String get fileTypeLabel {
    switch (fileType) {
      case 'pdf':
        return 'PDF';
      case 'image':
        return 'تصویر';
      case 'audio':
        return 'صدا';
      case 'video':
        return 'ویدئو';
      case 'document':
        return 'سند';
      case 'archive':
        return 'آرشیو';
      default:
        return 'سایر';
    }
  }
}

// ============================================================
// 🌳 SyllabusNode — درخت سرفصل (section/lesson/text/quiz) بازگشتی
// ============================================================

class SyllabusNode {
  final int id;
  final int? course;
  final int? parent;
  final String title;
  final String? content;
  final String type; // section/lesson/text/quiz
  final int sortOrder;
  final int? duration;
  final bool isPreview;
  final bool isActive;
  final bool isLocked; // قفل ترتیبی — از سرور
  final List<SyllabusNode> children;
  final List<CourseFile> files;

  const SyllabusNode({
    required this.id,
    this.course,
    this.parent,
    required this.title,
    this.content,
    required this.type,
    this.sortOrder = 0,
    this.duration,
    this.isPreview = false,
    this.isActive = true,
    this.isLocked = false,
    this.children = const [],
    this.files = const [],
  });

  factory SyllabusNode.fromJson(Map<String, dynamic> json) {
    return SyllabusNode(
      id: _toInt(json['id']) ?? 0,
      course: _toInt(json['course']),
      parent: _toInt(json['parent']),
      title: (json['title'] ?? '').toString(),
      content: json['content']?.toString(),
      type: (json['type'] ?? 'lesson').toString(),
      sortOrder: _toInt(json['sort_order']) ?? 0,
      duration: _toInt(json['duration']),
      isPreview: _toBool(json['is_preview']),
      isActive: _toBool(json['is_active']),
      isLocked: _toBool(json['is_locked']),
      children: _toList(json['children'], SyllabusNode.fromJson),
      files: _toList(json['files'], CourseFile.fromJson),
    );
  }

  /// نسخه‌ای با فیلدهای داده‌شده — برای جابه‌جایی خوش‌بینانه درخت سرفصل
  SyllabusNode copyWith({
    String? type,
    int? sortOrder,
    List<SyllabusNode>? children,
    List<CourseFile>? files,
  }) {
    return SyllabusNode(
      id: id,
      course: course,
      parent: parent,
      title: title,
      content: content,
      type: type ?? this.type,
      sortOrder: sortOrder ?? this.sortOrder,
      duration: duration,
      isPreview: isPreview,
      isActive: isActive,
      isLocked: isLocked,
      children: children ?? this.children,
      files: files ?? this.files,
    );
  }

  bool get isSection => type == 'section';
  bool get isLesson => type == 'lesson';

  String get typeLabel {
    switch (type) {
      case 'section':
        return 'بخش';
      case 'lesson':
        return 'جلسه';
      case 'quiz':
        return 'آزمون';
      default:
        return 'متن';
    }
  }

  /// جمع فایل‌های ویدئویی این نود و فرزندانش
  List<CourseFile> allVideoFiles() => [
        ...files.where((f) => f.isVideo),
        ...children.expand((c) => c.allVideoFiles()),
      ];

  /// جمع مدت‌زمان (ثانیه) فایل‌های ویدئویی/صوتی این نود و فرزندانش
  int totalMediaDuration() {
    var sum = 0;
    for (final f in files) {
      if (f.isVideo || f.isAudio) sum += f.duration ?? 0;
    }
    for (final c in children) {
      sum += c.totalMediaDuration();
    }
    return sum;
  }
}

// ============================================================
// 📚 Course — لیست و جزئیات (فیلدهای detail فقط در جزئیات پر می‌شوند)
// ============================================================

class Course {
  final int id;
  final String title;
  final String slug;
  final String? summary;
  final String? description;
  final String? coverImage;
  final String? introVideo;
  final String? introVideoThumbnail;
  final int? introVideoDuration;

  final int? categoryId;
  final String? categoryTitle;
  final int? courseTypeId;
  final String? courseTypeTitle;
  final String? courseTypeCode; // فیلد type رکورد CourseType

  final String level; // beginner/intermediate/advanced/all
  final int duration;
  /// تعداد جلسات فعال (از annotate لیست) — برای برچسب زمان کاتالوگ.
  final int lessonsCount;
  final int? capacity;
  final String? meetingLink;
  final String? address;
  final String price; // رشته Decimal — "0" یا "500000"
  final bool isFree;

  /// پوشش اشتراک زنجیره (متقاضی ← مرکز ← منطقه) — سرور می‌گوید، نه محاسبهٔ محلی.
  final bool subscriptionCovered;
  final String status; // draft/published/suspended/archived
  final DateTime? startAt;
  final DateTime? endAt;
  final DateTime? publishAt;
  final bool isActive;
  final bool isPublished;
  final bool unlockSequentially; // قفل ترتیبی جلسات — تنظیم ادمین
  final DateTime? createdAt;

  final List<CourseTag> tags;
  final List<CourseInstructor> instructors;

  // فقط در Detail
  final CourseCategory? categoryDetail;
  final CourseType? courseTypeDetail;
  final int? centerId;
  final int? regionId;

  const Course({
    required this.id,
    required this.title,
    required this.slug,
    this.summary,
    this.description,
    this.coverImage,
    this.introVideo,
    this.introVideoThumbnail,
    this.introVideoDuration,
    this.categoryId,
    this.categoryTitle,
    this.courseTypeId,
    this.courseTypeTitle,
    this.courseTypeCode,
    this.level = 'beginner',
    this.duration = 0,
    this.lessonsCount = 0,
    this.capacity,
    this.meetingLink,
    this.address,
    this.price = '0',
    this.isFree = false,
    this.subscriptionCovered = false,
    this.status = 'draft',
    this.startAt,
    this.endAt,
    this.publishAt,
    this.isActive = true,
    this.isPublished = false,
    this.unlockSequentially = false,
    this.createdAt,
    this.tags = const [],
    this.instructors = const [],
    this.categoryDetail,
    this.courseTypeDetail,
    this.centerId,
    this.regionId,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    final categoryDetailJson = json['category_detail'];
    final typeDetailJson = json['course_type_detail'];
    final tagsJson = json['tags'];
    final instructorsJson = json['instructors'];
    return Course(
      id: _toInt(json['id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      summary: json['summary']?.toString(),
      description: json['description']?.toString(),
      coverImage: json['cover_image']?.toString(),
      introVideo: json['intro_video']?.toString(),
      introVideoThumbnail: json['intro_video_thumbnail']?.toString(),
      introVideoDuration: _toInt(json['intro_video_duration']),
      categoryId: _toInt(json['category']),
      categoryTitle: json['category_title']?.toString(),
      courseTypeId: _toInt(json['course_type']),
      courseTypeTitle: json['course_type_title']?.toString(),
      courseTypeCode: json['course_type_code']?.toString(),
      level: (json['level'] ?? 'beginner').toString(),
      duration: _toInt(json['duration']) ?? 0,
      lessonsCount: _toInt(json['lessons_count']) ?? 0,
      capacity: _toInt(json['capacity']),
      meetingLink: json['meeting_link']?.toString(),
      address: json['address']?.toString(),
      price: (json['price'] ?? '0').toString(),
      isFree: _toBool(json['is_free']),
      subscriptionCovered: json['subscription_covered'] == true,
      status: (json['status'] ?? 'draft').toString(),
      startAt: _toDate(json['start_at']),
      endAt: _toDate(json['end_at']),
      publishAt: _toDate(json['publish_at']),
      isActive: _toBool(json['is_active']),
      isPublished: _toBool(json['is_published']),
      unlockSequentially: _toBool(json['unlock_sequentially']),
      createdAt: _toDate(json['created_at']),
      tags: tagsJson is List
          ? tagsJson
              .whereType<Map<String, dynamic>>()
              .map(CourseTag.fromJson)
              .toList()
          : const [],
      instructors: instructorsJson is List
          ? instructorsJson
              .whereType<Map<String, dynamic>>()
              .map(CourseInstructor.fromJson)
              .toList()
          : const [],
      categoryDetail: categoryDetailJson is Map<String, dynamic>
          ? CourseCategory.fromJson(categoryDetailJson)
          : null,
      courseTypeDetail: typeDetailJson is Map<String, dynamic>
          ? CourseType.fromJson(typeDetailJson)
          : null,
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
    );
  }

  // ---------- getters کمکی UI ----------

  bool get isDraft => status == 'draft';
  bool get isSuspended => status == 'suspended';
  bool get isArchived => status == 'archived';

  String get statusLabel {
    switch (status) {
      case 'published':
        return 'منتشرشده';
      case 'suspended':
        return 'معلق';
      case 'archived':
        return 'بایگانی';
      default:
        return 'پیش‌نویس';
    }
  }

  String get levelLabel {
    switch (level) {
      case 'beginner':
        return 'مقدماتی';
      case 'intermediate':
        return 'متوسط';
      case 'advanced':
        return 'پیشرفته';
      default:
        return 'همه سطوح';
    }
  }

  String get priceLabel {
    if (isFree) return 'رایگان';
    final value = num.tryParse(price) ?? 0;
    if (value <= 0) return 'رایگان';
    return '${_faNum(value)} تومان';
  }

  /// قیمت نمایشی (تومان) — authoritative نیست؛ مبلغ نهایی از Preview سرور.
  int get priceInt => isFree ? 0 : (num.tryParse(price)?.toInt() ?? 0);

  /// دورهٔ رایگان برچسب پوشش لازم ندارد؛ فقط قیمتِ واقعیِ پوشش‌داده‌شده.
  bool get showsSubscriptionCoverage => subscriptionCovered && priceInt > 0;

  /// نوع مؤثر دوره — اولویت با courseTypeDetail.type سپس course_type_code
  String get effectiveTypeCode =>
      (courseTypeDetail?.type.isNotEmpty == true
          ? courseTypeDetail!.type
          : (courseTypeCode ?? ''))
          .toLowerCase();

  /// باگ ۳۵ — عنوان واقعی CourseType (مثلاً «آنلاین»)؛ نگاشت ثابت کد را
  /// فقط وقتی عنوان API خالی است به کار می‌بریم.
  String get typeLabel {
    final apiTitle = (courseTypeDetail?.title ?? courseTypeTitle ?? '').trim();
    if (apiTitle.isNotEmpty) return apiTitle;
    return staticCourseTypeLabel(
      effectiveTypeCode,
      fallback: courseTypeCode ?? '—',
    );
  }

  /// نمایش لینک جلسه فقط وقتی نوع لینک می‌خواهد و مقدار پر است
  bool get showsMeetingLink =>
      typeNeedsLink(effectiveTypeCode) &&
      (meetingLink?.trim().isNotEmpty ?? false);

  /// نمایش آدرس فقط وقتی نوع آدرس می‌خواهد و مقدار پر است
  bool get showsAddress =>
      typeNeedsAddress(effectiveTypeCode) &&
      (address?.trim().isNotEmpty ?? false);

  String? get displayMeetingLink =>
      showsMeetingLink ? meetingLink!.trim() : null;

  String? get displayAddress => showsAddress ? address!.trim() : null;

  /// برچسب فیلد لینک بر اساس نوع
  String get meetingLinkFieldLabel {
    final code = effectiveTypeCode;
    if (code == 'webinar' || code == 'hybrid_webinar' || code == 'hybrid') {
      return 'لینک وبینار / جلسه';
    }
    return 'لینک دسترسی';
  }

  /// مدرسین به ترتیب sort_order (همان ترتیب API)
  List<CourseInstructor> get sortedInstructors {
    if (instructors.length <= 1) return List.of(instructors);
    final copy = List<CourseInstructor>.of(instructors);
    copy.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.id.compareTo(b.id);
    });
    return copy;
  }

  static String instructorDisplayName(CourseInstructor instructor) {
    final full = instructor.fullName?.trim();
    if (full != null && full.isNotEmpty) return full;
    final user = instructor.username?.trim();
    if (user != null && user.isNotEmpty) return user;
    return '';
  }

  String? get primaryInstructorName {
    if (instructors.isEmpty) return null;
    final primary = instructors.where((i) => i.role == 'primary').toList();
    final pick = primary.isNotEmpty ? primary.first : instructors.first;
    final name = instructorDisplayName(pick);
    return name.isEmpty ? null : name;
  }

  /// نقش مدرس اصلی/اول دوره (primary/assistant/guest) به فارسی
  String? get primaryInstructorRoleLabel {
    if (instructors.isEmpty) return null;
    final primary = instructors.where((i) => i.role == 'primary').toList();
    final pick = primary.isNotEmpty ? primary.first : instructors.first;
    return pick.displayRole;
  }

  /// برچسب‌های واقعی دوره (نام‌ها)
  List<String> get tagNames => tags.map((t) => t.name).toList();
}

// ============================================================
// 📄 CoursePaginated — {results, count, total_pages, current_page, ...}
// ============================================================

class CoursePaginated<T> {
  final List<T> results;
  final int count;
  final int totalPages;
  final int currentPage;
  final bool hasNext;
  final bool hasPrevious;

  const CoursePaginated({
    required this.results,
    required this.count,
    required this.totalPages,
    required this.currentPage,
    required this.hasNext,
    required this.hasPrevious,
  });

  factory CoursePaginated.fromData(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is List) {
      return CoursePaginated(
        results: data
            .whereType<Map<String, dynamic>>()
            .map(fromJson)
            .toList(),
        count: data.length,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );
    }
    final map = (data is Map<String, dynamic>) ? data : <String, dynamic>{};
    return CoursePaginated(
      results: _toList(map['results'], fromJson),
      count: _toInt(map['count']) ?? 0,
      totalPages: _toInt(map['total_pages']) ?? 1,
      currentPage: _toInt(map['current_page']) ?? 1,
      hasNext: map['has_next'] == true,
      hasPrevious: map['has_previous'] == true,
    );
  }
}

// ============================================================
// 🔧 Helpers
// ============================================================

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return v?.toString() == 'true' || v?.toString() == 'True';
}

List<T> _toList<T>(dynamic v, T Function(Map<String, dynamic>) fromJson) {
  if (v is! List) return const [];
  final out = <T>[];
  for (final item in v) {
    if (item is Map<String, dynamic>) {
      out.add(fromJson(item));
    } else if (item is Map) {
      // JSON گاهی Map<dynamic, dynamic> می‌دهد؛ بدون این، children خالی می‌ماند
      out.add(fromJson(Map<String, dynamic>.from(item)));
    }
  }
  return out;
}

/// تبدیل اعداد به رقم فارسی (مطابق _faNum بلاگ)
String _faNum(num value) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final digits = value.toString();
  final buffer = StringBuffer();
  for (final ch in digits.runes) {
    final c = String.fromCharCode(ch);
    buffer.write(int.tryParse(c) != null ? fa[int.parse(c)] : c);
  }
  return buffer.toString();
}
