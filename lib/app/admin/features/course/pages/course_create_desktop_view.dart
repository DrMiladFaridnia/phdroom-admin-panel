// lib/app/pages/customer/course_create_desktop_view.dart
//
// «استودیوی دوره» — ایجاد / ویرایش دوره آموزشی (RTL فارسی)
// هم‌سبک با «ایجاد خبر»:
//   - هدر گرادیانی تم‌محور + وضعیت/پیشرفت
//   - سکشن‌شِل شماره‌دار + پنل رسانه
//   - همه رنگ‌ها از context.palette / studio*
// چیدمان: راست فرم | چپ رسانه/پیش‌نمایش — زیر ۱۰۰۰px ستونی

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/course/models/static_course_types.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/app/admin/features/course/services/course_create_draft_store.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart'
    show MatchmakingDateField;

// ============================================================
// 🎨 Course Studio — shared with News Studio language
// ============================================================
const String _kFont = 'Vazirmatn';
const double _kDesktopBreak = 1000;
const double _kMobileBreak = 640;

String _studioStep(int n) {
  final fa = '۰۱۲۳۴۵۶۷۸۹';
  final raw = n.toString().padLeft(2, '0');
  return raw.split('').map((c) => fa[int.parse(c)]).join();
}

/// حجم بایتی به متن فارسی برای نوار پیشرفت آپلود فایل دوره
String? _uploadSizeLabel(int? bytes) {
  if (bytes == null || bytes <= 0) return null;
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).toPersianDigit()} مگابایت';
  }
  return '${(bytes / 1024).toStringAsFixed(0).toPersianDigit()} کیلوبایت';
}

/// سطح دوره — دقیقاً choices serializers/Course.Level در بک‌اند
const List<(String, String)> _kLevels = [
  ('beginner', 'مقدماتی'),
  ('intermediate', 'متوسط'),
  ('advanced', 'پیشرفته'),
  ('all', 'همه سطوح'),
];

// ============================================================
// 🎛 State فرم
// ============================================================

class _CourseCreateFormState extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();

  final titleCtrl = TextEditingController();
  final shortDescCtrl = TextEditingController();
  final fullDescCtrl = TextEditingController();
  final capacityCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final durationCtrl = TextEditingController();
  final introVideoDurationCtrl = TextEditingController();
  final tagCtrl = TextEditingController();
  final meetingLinkCtrl = TextEditingController();
  final addressCtrl = TextEditingController();

  String level = 'مقدماتی';

  int selectedTypeIndex = 0;
  bool isFree = false;
  bool unlockSequentially = false;
  bool isActive = true;
  bool isBold = false;
  bool isItalic = false;

  // تاریخ‌های انتخاب‌شده (میلادی) + نمایش شمسی
  DateTime? publishDate;
  DateTime? startDate;
  DateTime? endDate;
  String publishDateText = '';
  String startDateText = '';
  String endDateText = '';

  // ── داده‌های واقعی API (LMS) ──
  List<CourseType> courseTypes = const [];
  CourseType? selectedCourseType;
  List<CourseCategory> courseCategories = const [];
  int? selectedCategoryId;
  List<CourseTag> allTags = const [];
  final List<CourseTag> selectedTags = [];
  List<SyllabusNode> syllabus = const [];
  List<CourseFile> courseFiles = const [];

  /// فایل‌های آماده‌شده در حالت ایجاد — پس از ساخت دوره آپلود می‌شوند
  final List<(XFile, CourseFileFormResult)> pendingFiles = [];

  /// سرفصل‌های ساخته‌شده قبل از ذخیرهٔ دوره — در دیالوگ موقت نگه داشته
  /// و بلافاصله پس از ساخت دوره روی سرور ثبت می‌شوند
  final List<SyllabusNode> pendingSyllabus = [];

  /// فایل‌های چسبیده به سرفصل موقت — پس از ثبت درخت آپلود می‌شوند
  final List<PendingSyllabusFile> pendingSyllabusFiles = [];

  /// مدرس‌های انتخاب‌شده قبل از ذخیرهٔ دوره
  final List<CourseInstructor> pendingInstructors = [];
  final Set<int> expandedSections = {};

  XFile? coverImage;
  XFile? introVideo;
  XFile? introVideoThumbnail;
  String? serverCoverUrl;
  String? serverIntroVideoUrl;
  String? serverIntroThumbUrl;

  /// فلگ پاک‌سازی رسانهٔ سرور در PATCH (clear_* بک‌اند)
  bool clearCoverImage = false;
  bool clearIntroVideo = false;
  bool clearIntroVideoThumbnail = false;

  int? editCourseId;
  bool isPublishedCourse = false;
  bool initialLoading = true;
  bool fileUploading = false;
  int fileUploadSent = 0;
  int fileUploadTotal = 0;
  String? fileUploadName;

  /// خطاهای field-level بک‌اند (کلید → پیام)
  final Map<String, String> serverErrors = {};

  /// نوع کدِ نوع دوره (webinar/online/offline/workshop/hybrid_*)
  String get typeCode {
    final raw = selectedCourseType?.type.isNotEmpty == true
        ? selectedCourseType!.type
        : (selectedCourseType?.code ?? '');
    return raw.toLowerCase();
  }

  /// اینپوت‌های وابسته به نوع ثابت
  bool get capacityRequired => typeNeedsCapacity(typeCode);
  bool get linkRequired => typeNeedsLink(typeCode);
  bool get addressRequired => typeNeedsAddress(typeCode);
  bool get isScheduledType => typeIsScheduled(typeCode);

  /// آیا اصلاً نوعی انتخاب شده؟ (تا فیلدهای وابسته به نوع ظاهر شوند)
  bool get typeSelected => selectedCourseType != null;

  bool get hasCourseId => editCourseId != null;

  int get totalLessons => syllabus
      .expand((s) => [s, ...s.children])
      .where((s) => !s.isSection)
      .length;

  String get previewTitle =>
      titleCtrl.text.trim().isEmpty ? 'عنوان دوره شما' : titleCtrl.text.trim();

  String get previewDesc => shortDescCtrl.text.trim().isEmpty
      ? 'توضیح کوتاه دوره اینجا نمایش داده می‌شود'
      : shortDescCtrl.text.trim();

  String get previewCategory => selectedCategoryId == null
      ? 'بدون دسته'
      : (courseCategories
                .where((c) => c.id == selectedCategoryId)
                .firstOrNull
                ?.title ??
            'بدون دسته');

  String get previewLevel => level;

  String? Function(String?) requiredValidator(String message) =>
      (String? v) => (v == null || v.trim().isEmpty) ? message : null;

  void insertPrefix(String prefix) {
    final sel = fullDescCtrl.selection;
    final text = fullDescCtrl.text;
    final start = sel.start < 0 ? text.length : sel.start;
    final updated = text.substring(0, start) + prefix + text.substring(start);
    fullDescCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + prefix.length),
    );
  }

  void clearServerError(String key) => serverErrors.remove(key);

  String get titleError => serverErrors['title'] ?? '';
  String get descriptionError => serverErrors['description'] ?? '';
  String get priceError => serverErrors['price'] ?? '';
  String get capacityError => serverErrors['capacity'] ?? '';
  String get durationError => serverErrors['duration'] ?? '';
  String get categoryError => serverErrors['category'] ?? '';
  String get courseTypeError => serverErrors['course_type'] ?? '';
  String get meetingLinkError => serverErrors['meeting_link'] ?? '';
  String get addressError => serverErrors['address'] ?? '';
  String get startAtError => serverErrors['start_at'] ?? '';
  String get endAtError => serverErrors['end_at'] ?? '';
  String get publishAtError => serverErrors['publish_at'] ?? '';
  String get syllabusError => serverErrors['syllabus'] ?? '';

  void disposeControllers() {
    titleCtrl.dispose();
    shortDescCtrl.dispose();
    fullDescCtrl.dispose();
    capacityCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    introVideoDurationCtrl.dispose();
    tagCtrl.dispose();
    meetingLinkCtrl.dispose();
    addressCtrl.dispose();
  }
}

// ============================================================
// 🖥 صفحه اصلی
// ============================================================

class CourseCreateDesktopView extends StatefulWidget {
  const CourseCreateDesktopView({
    super.key,
    this.courseId,
    this.initialCourseTypeId,
    this.initialCourseTypeKey,
  });

  /// ویرایش: شناسه دوره موجود
  final int? courseId;

  /// نوع انتخاب‌شده در دیالوگ انتخاب نوع (فقط ایجاد)
  final int? initialCourseTypeId;

  /// کلید `CourseType.type` انتخاب‌شده در دیالوگ «برنامه ات چیه؟»
  /// (مثل workshop/online) — اگر در API پیدا شود پیش‌انتخاب می‌شود
  final String? initialCourseTypeKey;

  @override
  State<CourseCreateDesktopView> createState() =>
      _CourseCreateDesktopViewState();
}

class _CourseCreateDesktopViewState extends State<CourseCreateDesktopView> {
  final _CourseCreateFormState _st = _CourseCreateFormState();
  final CourseService _service = CourseService();
  final ImagePicker _picker = ImagePicker();
  bool _saving = false;
  bool _addingTag = false;
  late final CourseDraftAutosave _draftAutosave;
  bool _draftRestored = false;

  /// اسکوپ center/region همهٔ درخواست‌های بک‌اند + گیت دسترسی
  CenterProvider? _center;
  PermissionCacheProvider? _permissions;
  bool _permissionLoadRequested = false;

  int? get _centerId => _center?.centerId;
  int? get _regionId => _center?.regionId;

  /// عملیات مدیریتی (سرفصل/فایل): در حالت ویرایش canEdit،
  /// در حالت ایجاد دورهٔ تازه‌ساخته‌شده با canAdd هم مجاز است
  bool get _canManage {
    final permissions = _permissions;
    if (permissions == null || !permissions.isLoaded) return false;
    if (widget.courseId != null) return permissions.canEdit('/course/courses');
    return permissions.canAdd('/course/courses') ||
        permissions.canEdit('/course/courses');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _center = Provider.of<CenterProvider>(context, listen: false);
    final permissions = PermissionCacheProvider.of(context);
    _permissions = permissions;
    if (!permissions.isLoaded && !_permissionLoadRequested) {
      _permissionLoadRequested = true;
      // بعد از build — notifyListeners در فاز build ممنوع است
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final center = _center;
        if (!mounted || center == null) return;
        permissions.loadPermissions(
          centerId: center.centerId,
          regionId: center.regionId,
        );
      });
    }
  }

  /// HTML اولیهٔ ادیتور — در حالت ویرایش از API خوانده می‌شود (یک‌بار)
  String? _initialDescriptionHtml;

  String get _draftOwnerId {
    final user = AuthProvider.active?.user;
    final id = user?.id;
    if (id == null) return '';
    return id.toString();
  }

  @override
  void initState() {
    super.initState();
    _draftAutosave = CourseDraftAutosave(_persistLocalDraft);
    _attachDraftListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  void _attachDraftListeners() {
    void bump() {
      if (widget.courseId != null || _st.hasCourseId) return;
      _draftAutosave.schedule();
    }

    for (final c in [
      _st.titleCtrl,
      _st.shortDescCtrl,
      _st.fullDescCtrl,
      _st.capacityCtrl,
      _st.priceCtrl,
      _st.durationCtrl,
      _st.meetingLinkCtrl,
      _st.addressCtrl,
    ]) {
      c.addListener(bump);
    }
  }

  Future<void> _persistLocalDraft() async {
    if (widget.courseId != null || _st.hasCourseId) return;
    final owner = _draftOwnerId;
    if (owner.isEmpty) return;
    final title = _st.titleCtrl.text.trim();
    final desc = _st.fullDescCtrl.text.trim();
    if (title.isEmpty && desc.isEmpty && _st.pendingSyllabus.isEmpty) return;
    await CourseCreateDraftStore.save(owner, {
      'title': _st.titleCtrl.text,
      'summary': _st.shortDescCtrl.text,
      'description': _st.fullDescCtrl.text,
      'capacity': _st.capacityCtrl.text,
      'price': _st.priceCtrl.text,
      'duration': _st.durationCtrl.text,
      'meeting_link': _st.meetingLinkCtrl.text,
      'address': _st.addressCtrl.text,
      'level': _st.level,
      'is_free': _st.isFree,
      'unlock_sequentially': _st.unlockSequentially,
      'is_active': _st.isActive,
      'course_type_id': _st.selectedCourseType?.id,
      'course_type_key': _st.typeCode,
      'category_id': _st.selectedCategoryId,
      'tag_ids': _st.selectedTags.map((t) => t.id).toList(),
      'start_at': _st.startDate?.toIso8601String(),
      'end_at': _st.endDate?.toIso8601String(),
      'publish_at': _st.publishDate?.toIso8601String(),
      'pending_syllabus': _st.pendingSyllabus.map(_syllabusToDraft).toList(),
    });
  }

  Map<String, dynamic> _syllabusToDraft(SyllabusNode n) => {
        'id': n.id,
        'parent': n.parent,
        'title': n.title,
        'content': n.content,
        'type': n.type,
        'sort_order': n.sortOrder,
        'duration': n.duration,
        'is_preview': n.isPreview,
        'children': n.children.map(_syllabusToDraft).toList(),
      };

  SyllabusNode _syllabusFromDraft(Map<String, dynamic> json) {
    final childrenRaw = json['children'];
    final children = childrenRaw is List
        ? childrenRaw
            .whereType<Map>()
            .map((e) => _syllabusFromDraft(Map<String, dynamic>.from(e)))
            .toList()
        : <SyllabusNode>[];
    return SyllabusNode(
      id: int.tryParse('${json['id']}') ?? 0,
      parent: int.tryParse('${json['parent']}'),
      title: (json['title'] ?? '').toString(),
      content: json['content']?.toString(),
      type: (json['type'] ?? 'section').toString(),
      sortOrder: int.tryParse('${json['sort_order']}') ?? 0,
      duration: int.tryParse('${json['duration']}'),
      isPreview: json['is_preview'] == true,
      children: children,
    );
  }

  Future<void> _restoreLocalDraftIfAny() async {
    if (widget.courseId != null || _draftRestored) return;
    final owner = _draftOwnerId;
    if (owner.isEmpty) return;
    final draft = await CourseCreateDraftStore.load(owner);
    if (!mounted || draft == null) return;
    final title = (draft['title'] ?? '').toString().trim();
    final description = (draft['description'] ?? '').toString().trim();
    final pending = draft['pending_syllabus'];
    if (title.isEmpty && description.isEmpty && pending is! List) return;

    setState(() {
      _st.titleCtrl.text = (draft['title'] ?? '').toString();
      _st.shortDescCtrl.text = (draft['summary'] ?? '').toString();
      _st.fullDescCtrl.text = (draft['description'] ?? '').toString();
      _initialDescriptionHtml = _st.fullDescCtrl.text;
      _st.capacityCtrl.text = (draft['capacity'] ?? '').toString();
      _st.priceCtrl.text = (draft['price'] ?? '').toString();
      _st.durationCtrl.text = (draft['duration'] ?? '').toString();
      _st.meetingLinkCtrl.text = (draft['meeting_link'] ?? '').toString();
      _st.addressCtrl.text = (draft['address'] ?? '').toString();
      _st.level = (draft['level'] ?? _st.level).toString();
      _st.isFree = draft['is_free'] == true;
      _st.unlockSequentially = draft['unlock_sequentially'] == true;
      _st.isActive = draft['is_active'] != false;
      final typeId = int.tryParse('${draft['course_type_id']}');
      final typeKey = (draft['course_type_key'] ?? '').toString().toLowerCase();
      if (typeId != null && typeId > 0) {
        _st.selectedCourseType =
            _st.courseTypes.where((t) => t.id == typeId).firstOrNull;
      }
      if (_st.selectedCourseType == null && typeKey.isNotEmpty) {
        _st.selectedCourseType = _st.courseTypes
            .where(
              (t) =>
                  t.type.toLowerCase() == typeKey ||
                  t.code.toLowerCase() == typeKey,
            )
            .firstOrNull;
      }
      _st.selectedCategoryId = int.tryParse('${draft['category_id']}');
      final tagIds = (draft['tag_ids'] is List)
          ? (draft['tag_ids'] as List)
              .map((e) => int.tryParse('$e'))
              .whereType<int>()
              .toSet()
          : <int>{};
      _st.selectedTags
        ..clear()
        ..addAll(_st.allTags.where((t) => tagIds.contains(t.id)));
      DateTime? parseDt(Object? raw) {
        final s = raw?.toString();
        if (s == null || s.isEmpty) return null;
        return DateTime.tryParse(s);
      }

      String jalali(DateTime? d) {
        if (d == null) return '';
        final j = Jalali.fromDateTime(d.toLocal());
        return '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
      }

      _st.startDate = parseDt(draft['start_at']);
      _st.endDate = parseDt(draft['end_at']);
      _st.publishDate = parseDt(draft['publish_at']);
      _st.startDateText = jalali(_st.startDate);
      _st.endDateText = jalali(_st.endDate);
      _st.publishDateText = jalali(_st.publishDate);
      if (pending is List) {
        _st.pendingSyllabus
          ..clear()
          ..addAll(
            pending
                .whereType<Map>()
                .map((e) => _syllabusFromDraft(Map<String, dynamic>.from(e))),
          );
      }
      _draftRestored = true;
    });
    ToastService().showSuccessGlobal(
      'پیش‌نویس ذخیره‌شده بازیابی شد. در صورت نیاز کاور/ویدیو را دوباره انتخاب کنید.',
    );
  }

  Future<void> _clearLocalDraft() async {
    _draftAutosave.cancel();
    await CourseCreateDraftStore.clear(_draftOwnerId);
  }

  @override
  void didUpdateWidget(covariant CourseCreateDesktopView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // اگر Key نبود و فقط query عوض شد، media دورهٔ قبلی را دور بریز.
    if (oldWidget.courseId != widget.courseId ||
        oldWidget.initialCourseTypeId != widget.initialCourseTypeId ||
        oldWidget.initialCourseTypeKey != widget.initialCourseTypeKey) {
      _resetMediaState();
      _st.editCourseId = widget.courseId;
      _st.initialLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _bootstrap();
      });
    }
  }

  void _resetMediaState() {
    _st.coverImage = null;
    _st.introVideo = null;
    _st.introVideoThumbnail = null;
    _st.serverCoverUrl = null;
    _st.serverIntroVideoUrl = null;
    _st.serverIntroThumbUrl = null;
    _st.clearCoverImage = false;
    _st.clearIntroVideo = false;
    _st.clearIntroVideoThumbnail = false;
    _st.pendingFiles.clear();
    _st.pendingSyllabus.clear();
    _st.pendingSyllabusFiles.clear();
    _st.pendingInstructors.clear();
    _st.courseFiles = const [];
    _st.syllabus = const [];
  }

  Future<void> _bootstrap() async {
    // ۱) انواع دوره + دسته‌بندی‌ها + تگ‌ها — همه از API
    final results = await Future.wait([
      _service.getAllCourseTypes(centerId: _centerId, regionId: _regionId),
      _service.getAllCategories(centerId: _centerId, regionId: _regionId),
      _service.getAllTags(centerId: _centerId, regionId: _regionId),
    ]);
    if (!mounted) return;

    final typesResult = results[0];
    final catsResult = results[1];
    final tagsResult = results[2];

    if (typesResult['success'] == true) {
      final types = (typesResult['data'] as List? ?? const [])
          .cast<CourseType>();
      // فقط انواع ثابت — اگر API خالی بود از تعریف استاتیک با id=0 موقت
      final staticAligned = _alignStaticTypes(types);
      setState(() {
        _st.courseTypes = staticAligned;
        // نوع اولیه: از دیالوگ انتخاب نوع، یا کلید نوع
        if (widget.initialCourseTypeId != null) {
          _st.selectedCourseType = staticAligned
              .where((t) => t.id == widget.initialCourseTypeId)
              .firstOrNull;
        }
        if (_st.selectedCourseType == null &&
            widget.initialCourseTypeKey != null &&
            widget.initialCourseTypeKey!.isNotEmpty) {
          final key = widget.initialCourseTypeKey!.toLowerCase();
          _st.selectedCourseType = staticAligned
              .where(
                (t) =>
                    t.type.toLowerCase() == key || t.code.toLowerCase() == key,
              )
              .firstOrNull;
        }
      });
    } else {
      // حتی بدون API، کارت‌های ثابت را نشان بده
      setState(() {
        _st.courseTypes = _alignStaticTypes(const []);
        if (widget.initialCourseTypeKey != null &&
            widget.initialCourseTypeKey!.isNotEmpty) {
          final key = widget.initialCourseTypeKey!.toLowerCase();
          _st.selectedCourseType = _st.courseTypes
              .where(
                (t) =>
                    t.type.toLowerCase() == key || t.code.toLowerCase() == key,
              )
              .firstOrNull;
        }
      });
    }
    if (catsResult['success'] == true) {
      final cats = (catsResult['data'] as List? ?? const [])
          .cast<CourseCategory>();
      setState(() => _st.courseCategories = cats);
    }
    if (tagsResult['success'] == true) {
      final tags = (tagsResult['data'] as List? ?? const []).cast<CourseTag>();
      setState(() => _st.allTags = tags);
    }

    // ۲) حالت ویرایش: پیش‌پرکردن فرم از API (source of truth)
    if (widget.courseId != null) {
      await _loadCourse(widget.courseId!);
    } else {
      // ایجاد جدید: اگر نشست قبلی قطع شده بود، پیش‌نویس محلی را برگردان
      await _restoreLocalDraftIfAny();
    }
    if (mounted) {
      setState(() {
        _st.initialLoading = false;
        _st.serverErrors.clear();
      });
    }
  }

  /// خوانش کامل دوره + سرفصل + فایل‌ها از بک‌اند
  Future<void> _loadCourse(int courseId) async {
    final result = await _service.getCourse(
      courseId,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final course = result['data'] as Course;
      _st.editCourseId = course.id;
      _st.isPublishedCourse = course.isPublished;
      _st.titleCtrl.text = course.title;
      _st.shortDescCtrl.text = course.summary ?? '';
      _st.fullDescCtrl.text = course.description ?? '';
      _initialDescriptionHtml = course.description ?? '';
      _st.capacityCtrl.text = course.capacity == null
          ? ''
          : PersianNumbers.grouped(course.capacity!);
      _st.durationCtrl.text = course.duration > 0
          ? PersianNumbers.grouped(course.duration)
          : '';
      _st.introVideoDurationCtrl.text = course.introVideoDuration == null
          ? ''
          : PersianNumbers.grouped(course.introVideoDuration!);
      _st.priceCtrl.text = course.isFree
          ? ''
          : PersianNumbers.grouped(course.price);
      _st.isFree = course.isFree;
      _st.unlockSequentially = course.unlockSequentially;
      _st.isActive = course.isActive;
      _st.selectedCategoryId = course.categoryId;
      _st.level = course.levelLabel;
      _st.serverCoverUrl = course.coverImage;
      _st.serverIntroVideoUrl = course.introVideo;
      _st.serverIntroThumbUrl = course.introVideoThumbnail;
      _st.selectedCourseType =
          course.courseTypeDetail ??
          _st.courseTypes.where((t) => t.id == course.courseTypeId).firstOrNull;
      // اگر نوع قدیمی hybrid بود، به کارت ثابت hybrid_webinar مپ کن
      if (_st.selectedCourseType != null) {
        final code = (_st.selectedCourseType!.type.isNotEmpty
                ? _st.selectedCourseType!.type
                : _st.selectedCourseType!.code)
            .toLowerCase();
        final mapped = code == 'hybrid' ? 'hybrid_webinar' : code;
        final match = _st.courseTypes
            .where(
              (t) =>
                  t.type.toLowerCase() == mapped ||
                  t.code.toLowerCase() == mapped,
            )
            .firstOrNull;
        if (match != null) _st.selectedCourseType = match;
      }
      _st.meetingLinkCtrl.text = course.meetingLink ?? '';
      _st.addressCtrl.text = course.address ?? '';
      _st.selectedTags
        ..clear()
        ..addAll(course.tags);
      // تاریخ‌ها: مقادیر شمسی نمایشی از روی DateTime میلادی بک‌اند
      if (course.publishAt != null) {
        final j = Jalali.fromDateTime(course.publishAt!.toLocal());
        _st.publishDate = course.publishAt;
        _st.publishDateText = _jalaliText(j);
      }
      if (course.startAt != null) {
        final j = Jalali.fromDateTime(course.startAt!.toLocal());
        _st.startDate = course.startAt;
        _st.startDateText = _jalaliText(j);
      }
      if (course.endAt != null) {
        final j = Jalali.fromDateTime(course.endAt!.toLocal());
        _st.endDate = course.endAt;
        _st.endDateText = _jalaliText(j);
      }
      await Future.wait([_loadSyllabus(), _loadFiles()]);
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت اطلاعات دوره',
      );
    }
  }

  Future<void> _loadSyllabus() async {
    if (_st.editCourseId == null) return;
    final result = await _service.getSyllabus(
      _st.editCourseId!,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _st.syllabus = (result['data'] as List? ?? const [])
            .cast<SyllabusNode>();
      });
    }
  }

  Future<void> _loadFiles() async {
    if (_st.editCourseId == null) return;
    final result = await _service.getCourseFiles(
      _st.editCourseId!,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _st.courseFiles = (result['data'] as List? ?? const [])
            .cast<CourseFile>();
      });
    }
  }

  static String _jalaliText(Jalali j) =>
      '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}'
          .toPersianDigit();

  /// «۱,۴۵۰,۰۰۰» / «۱۴۵۰۰۰۰» → «1450000»
  static String _toEnglishDigits(String raw) => raw
      .trim()
      .toEnglishDigit()
      .replaceAll(',', '')
      .replaceAll('٬', '')
      .replaceAll(' ', '');

  int? get _durationValue =>
      int.tryParse(_toEnglishDigits(_st.durationCtrl.text));
  int? get _introVideoDurationValue =>
      int.tryParse(_toEnglishDigits(_st.introVideoDurationCtrl.text));
  int? get _capacityValue =>
      _st.isFree ? null : int.tryParse(_toEnglishDigits(_st.capacityCtrl.text));
  String get _priceValue =>
      _st.isFree ? '0' : _toEnglishDigits(_st.priceCtrl.text);

  /// هم‌تراز کردن لیست API با ۶ نوع ثابت (ترتیب و عنوان ثابت)
  List<CourseType> _alignStaticTypes(List<CourseType> apiTypes) {
    final byKey = <String, CourseType>{};
    for (final t in apiTypes) {
      final key = (t.type.isNotEmpty ? t.type : t.code).toLowerCase();
      byKey.putIfAbsent(key, () => t);
    }
    final out = <CourseType>[];
    for (var i = 0; i < kStaticCourseTypes.length; i++) {
      final s = kStaticCourseTypes[i];
      final api = byKey[s.code];
      out.add(
        CourseType(
          id: api?.id ?? 0,
          title: s.title,
          code: s.code,
          type: s.code,
          isActive: true,
          sortOrder: (i + 1) * 10,
        ),
      );
    }
    return out;
  }

  IconData _iconForType(String type) =>
      staticCourseTypeByCode(type)?.icon ?? Icons.school_rounded;

  String _labelForType(CourseType type) =>
      staticCourseTypeLabel(type.type.isNotEmpty ? type.type : type.code,
          fallback: type.title);

  /// کارت‌های نوع دوره — انواع ثابت
  List<(CourseType, String, IconData)> get _typeCards {
    return [
      for (final t in _st.courseTypes)
        (t, _labelForType(t), _iconForType(t.type)),
    ];
  }

  // ── ابزارهای مشترک ────────────────────────────────────────────

  void _snack(String message, {bool error = false}) {
    // نمایش پیام مطابق استاندارد پروژه (Toast overlay سراسری)
    if (error) {
      ToastService().showErrorGlobal(message);
    } else {
      ToastService().showSuccessGlobal(message);
    }
  }

  // ── انتخاب فایل‌های رسانه‌ای (image_picker — الگوی پروژه) ──────

  Future<void> _pickCover() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      setState(() {
        _st.coverImage = file;
        _st.clearCoverImage = false;
        _st.clearServerError('cover_image');
      });
    } catch (_) {
      _snack('امکان انتخاب تصویر وجود ندارد.', error: true);
    }
  }

  Future<void> _pickIntroVideo() async {
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file == null) return;
      setState(() {
        _st.introVideo = file;
        _st.clearIntroVideo = false;
      });
    } catch (_) {
      _snack('امکان انتخاب ویدیو وجود ندارد.', error: true);
    }
  }

  Future<void> _pickIntroThumb() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      setState(() {
        _st.introVideoThumbnail = file;
        _st.clearIntroVideoThumbnail = false;
      });
    } catch (_) {
      _snack('امکان انتخاب تصویر وجود ندارد.', error: true);
    }
  }

  void _clearCoverMedia() {
    setState(() {
      _st.coverImage = null;
      _st.serverCoverUrl = null;
      _st.clearCoverImage = true;
      _st.clearServerError('cover_image');
    });
  }

  void _clearIntroVideoMedia() {
    setState(() {
      _st.introVideo = null;
      _st.serverIntroVideoUrl = null;
      _st.clearIntroVideo = true;
    });
  }

  void _clearIntroThumbMedia() {
    setState(() {
      _st.introVideoThumbnail = null;
      _st.serverIntroThumbUrl = null;
      _st.clearIntroVideoThumbnail = true;
    });
  }

  String get _formCourseTitle =>
      _st.titleCtrl.text.trim().isEmpty ? 'دوره' : _st.titleCtrl.text.trim();

  /// آپلود فایل دوره با متادیتای کامل — فرم مشترک مدیر سرفصل (همه نوع‌ها)
  /// در حالت ایجاد، دوره هنوز شناسه ندارد؛ فایل و متادیتایش در همان فرم
  /// نگه داشته می‌شوند و بلافاصله پس از ساخت دوره آپلود می‌شوند.
  /// وقتی دوره ذخیره شده، آپلود داخل دیالوگ با نوار پیشرفت حجم انجام می‌شود.
  Future<void> _addCourseFile({String initialType = 'video'}) async {
    if (!_canManage || _st.fileUploading) return;
    final editCourseId = _st.editCourseId;
    final value = await showCourseFileFormDialog(
      context,
      courseTitle: _formCourseTitle,
      initialType: initialType,
      uploader: editCourseId == null
          ? null
          : (meta, onProgress) async {
              final picked = meta.file;
              if (picked == null) {
                return {'success': false, 'error': 'فایل انتخاب نشده است'};
              }
              return _service.createCourseFile(
                courseId: editCourseId,
                title: meta.title,
                file: picked,
                fileType: meta.fileType,
                isDownloadable: meta.downloadable,
                isPreview: meta.preview,
                duration: meta.duration,
                description: meta.description,
                sortOrder: _st.courseFiles.length,
                centerId: _centerId,
                regionId: _regionId,
                onSendProgress: onProgress,
              );
            },
    );
    final picked = value?.file;
    if (value == null || picked == null || !mounted) return;
    if (editCourseId == null) {
      setState(() => _st.pendingFiles.add((picked, value)));
      _snack('فایل آماده شد؛ پس از ذخیرهٔ دوره آپلود می‌شود.');
      return;
    }
    _snack('فایل با موفقیت آپلود شد');
    await _loadFiles();
  }

  /// ویرایش متادیتای فایل — بک‌اند در PATCH حجم/MIME را دوباره محاسبه
  /// نمی‌کند؛ برای تعویض بایت‌ها فایل را حذف و دوباره آپلود کنید.
  Future<void> _editCourseFile(CourseFile file) async {
    if (!_canManage || _st.fileUploading) return;
    final value = await showCourseFileFormDialog(
      context,
      courseTitle: _formCourseTitle,
      initialFile: file,
    );
    if (value == null || !mounted) return;
    final result = await _service.updateCourseFile(
      id: file.id,
      title: value.title,
      description: value.description,
      duration: value.duration,
      isDownloadable: value.downloadable,
      isPreview: value.preview,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      _snack('مشخصات فایل به‌روزرسانی شد');
      await _loadFiles();
    } else {
      _snack(
        result['error']?.toString() ?? 'خطا در به‌روزرسانی فایل',
        error: true,
      );
    }
  }

  Future<void> _deleteCourseFile(CourseFile file) async {
    if (_st.editCourseId == null || !_canManage) return;
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف فایل',
      message: 'آیا از حذف فایل «${file.title}» مطمئن هستید؟',
    );
    if (confirmed != true || !mounted) return;
    final result = await _service.deleteCourseFile(
      file.id,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      _snack('فایل حذف شد');
      await _loadFiles();
    } else {
      _snack(result['error']?.toString() ?? 'خطا در حذف فایل', error: true);
    }
  }

  void _removePendingFile(int index) {
    if (index >= _st.pendingFiles.length) return;
    setState(() => _st.pendingFiles.removeAt(index));
    _snack('فایل از فهرست انتظار حذف شد');
  }

  /// آپلود فایل‌های صف‌شده به‌محض ساخته‌شدن دوره. رکورد دیگر در بک‌اند وجود
  /// دارد، پس خطای آپلود «رد شدن ذخیرهٔ دوره» نیست و فقط گزارش می‌شود.
  Future<void> _flushPendingFiles(int courseId) async {
    if (_st.pendingFiles.isEmpty) return;
    final queue = List<(XFile, CourseFileFormResult)>.from(_st.pendingFiles);
    setState(() {
      _st.pendingFiles.clear();
      _st.fileUploading = true;
      _st.fileUploadSent = 0;
      _st.fileUploadTotal = 0;
      _st.fileUploadName = null;
    });
    var order = _st.courseFiles.length;
    String? firstError;
    for (final (file, meta) in queue) {
      int knownBytes = 0;
      try {
        knownBytes = await file.length();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _st.fileUploadName = meta.title;
        _st.fileUploadSent = 0;
        _st.fileUploadTotal = knownBytes;
      });
      final result = await _service.createCourseFile(
        courseId: courseId,
        title: meta.title,
        file: file,
        fileType: meta.fileType,
        isDownloadable: meta.downloadable,
        isPreview: meta.preview,
        duration: meta.duration,
        description: meta.description,
        sortOrder: order++,
        centerId: _centerId,
        regionId: _regionId,
        onSendProgress: (sent, total) {
          if (!mounted) return;
          setState(() {
            _st.fileUploadSent = sent;
            if (total > 0) _st.fileUploadTotal = total;
          });
        },
      );
      if (result['success'] != true) {
        // فایل ناموفق در صف می‌ماند تا بعد از ذخیره دوباره امتحان شود
        setState(() => _st.pendingFiles.add((file, meta)));
        firstError ??=
            result['error']?.toString() ?? 'خطا در آپلود فایل «${meta.title}»';
      }
    }
    if (!mounted) return;
    setState(() {
      _st.fileUploading = false;
      _st.fileUploadSent = 0;
      _st.fileUploadTotal = 0;
      _st.fileUploadName = null;
    });
    await _loadFiles();
    if (firstError != null) {
      _snack(
        'دوره ذخیره شد ولی آپلود ${_st.pendingFiles.length.toString().toPersianDigit()} فایل '
        'ناموفق بود و در فهرست ماند: $firstError',
        error: true,
      );
    }
  }

  /// ثبت سرفصل‌های موقت به‌محض ساخته‌شدن دوره — زیردرخت ناموفق در صف
  /// می‌ماند تا در ذخیرهٔ بعدی دوباره تلاش شود.
  Future<void> _flushPendingSyllabus(int courseId) async {
    if (_st.pendingSyllabus.isEmpty) return;
    final queue = [..._st.pendingSyllabus];
    setState(() => _st.pendingSyllabus.clear());
    final result = await _service.createSyllabusTree(
      courseId: courseId,
      nodes: queue,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    final idMap = _readIdMap(result['idMap']);
    if (result['success'] == true) {
      await _flushPendingSyllabusFiles(idMap);
    }
    if (result['success'] != true) {
      setState(() {
        _st.pendingSyllabus.addAll(
          (result['remaining'] as List).cast<SyllabusNode>(),
        );
      });
      _snack(
        'دوره ذخیره شد ولی ثبت سرفصل‌های موقت کامل نبود: '
        '${result['error'] ?? 'خطا'} — در ذخیرهٔ بعدی دوباره تلاش می‌شود.',
        error: true,
      );
    }
  }

  Map<int, int> _readIdMap(dynamic raw) {
    final out = <int, int>{};
    if (raw is! Map) return out;
    raw.forEach((key, value) {
      final id = key is int ? key : int.tryParse('$key');
      final server = value is int ? value : int.tryParse('$value');
      if (id != null && server != null) out[id] = server;
    });
    return out;
  }

  Future<void> _flushPendingSyllabusFiles(Map<int, int> idMap) async {
    if (_st.pendingSyllabusFiles.isEmpty) return;
    final queue = [..._st.pendingSyllabusFiles];
    setState(() => _st.pendingSyllabusFiles.clear());
    String? firstError;
    final failed = <PendingSyllabusFile>[];
    for (final pending in queue) {
      final syllabusId = idMap[pending.localNodeId];
      if (syllabusId == null) {
        failed.add(pending);
        firstError ??= 'سرفصل فایل «${pending.meta.title}» ثبت نشد';
        continue;
      }
      final result = await _service.uploadSyllabusFile(
        syllabusId: syllabusId,
        file: pending.file,
        title: pending.meta.title,
        fileType: pending.meta.fileType,
        duration: pending.meta.duration,
        description: pending.meta.description,
        isDownloadable: pending.meta.downloadable,
        isPreview: pending.meta.preview,
        centerId: _centerId,
        regionId: _regionId,
      );
      if (result['success'] != true) {
        failed.add(pending);
        firstError ??=
            result['error']?.toString() ??
            'خطا در آپلود «${pending.meta.title}»';
      }
    }
    if (!mounted) return;
    if (failed.isNotEmpty) {
      setState(() => _st.pendingSyllabusFiles.addAll(failed));
      _snack(
        'دوره ذخیره شد ولی آپلود ${failed.length.toString().toPersianDigit()} فایل سرفصل ناموفق بود: $firstError',
        error: true,
      );
    }
  }

  Future<void> _flushPendingInstructors(int courseId) async {
    if (_st.pendingInstructors.isEmpty) return;
    final queue = [..._st.pendingInstructors];
    setState(() => _st.pendingInstructors.clear());
    String? firstError;
    final failed = <CourseInstructor>[];
    for (final item in queue) {
      final userId = item.user;
      if (userId == null) {
        failed.add(item);
        firstError ??= 'شناسهٔ مدرس نامعتبر است';
        continue;
      }
      final result = await _service.addInstructor(
        courseId: courseId,
        userId: userId,
        role: item.role,
        sortOrder: item.sortOrder,
        centerId: _centerId,
        regionId: _regionId,
      );
      if (result['success'] != true) {
        failed.add(item);
        firstError ??= result['error']?.toString() ?? 'خطا در ثبت مدرس';
      }
    }
    if (!mounted) return;
    if (failed.isNotEmpty) {
      setState(() => _st.pendingInstructors.addAll(failed));
      _snack(
        'دوره ذخیره شد ولی ثبت ${failed.length.toString().toPersianDigit()} مدرس ناموفق بود: $firstError',
        error: true,
      );
    }
  }

  void _openSyllabusManager() {
    final courseId = _st.editCourseId;
    if (courseId == null) {
      // حالت موقت: درخت، فایل و مدرس در حافظهٔ فرم می‌مانند
      showCourseSyllabusManagerDialog(
        context,
        courseTitle: _formCourseTitle,
        canManage: _canManage,
        initialSyllabus: _st.pendingSyllabus,
        initialPendingFiles: _st.pendingSyllabusFiles,
        initialInstructors: _st.pendingInstructors,
        initialTags: _st.selectedTags,
        onLocalChanged: (nodes) {
          if (mounted) {
            setState(() {
              _st.pendingSyllabus
                ..clear()
                ..addAll(nodes);
            });
            _draftAutosave.schedule();
          }
        },
        onLocalFiles: (files) {
          if (!mounted) return;
          setState(() {
            _st.pendingSyllabusFiles
              ..clear()
              ..addAll(files);
          });
        },
        onLocalInstructors: (items) {
          if (!mounted) return;
          setState(() {
            _st.pendingInstructors
              ..clear()
              ..addAll(items);
          });
        },
        onLocalTags: (tags) {
          if (!mounted) return;
          setState(() {
            _st.selectedTags
              ..clear()
              ..addAll(tags);
          });
          _draftAutosave.schedule();
        },
      );
      return;
    }
    showCourseSyllabusManagerDialog(
      context,
      courseId: courseId,
      courseTitle: _formCourseTitle,
      canManage: _canManage,
    ).then((_) {
      if (mounted) {
        _loadSyllabus();
        _loadFiles();
      }
    });
  }

  /// افزودن برچسب: اگر از قبل وجود داشت همان؛ وگرنه در بک‌اند ساخته می‌شود
  Future<void> _addTag(String raw) async {
    final name = raw.trim();
    if (name.isEmpty || _addingTag) return;
    final existing = _st.allTags
        .where((t) => t.name.trim().toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (existing != null) {
      if (!_st.selectedTags.any((s) => s.id == existing.id)) {
        setState(() => _st.selectedTags.add(existing));
      }
      _st.tagCtrl.clear();
      return;
    }
    setState(() => _addingTag = true);
    final result = await _service.createTag(
      name: name,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    setState(() => _addingTag = false);
    if (result['success'] == true) {
      final tag = result['data'] as CourseTag;
      setState(() {
        _st.allTags = [..._st.allTags, tag];
        _st.selectedTags.add(tag);
        _st.tagCtrl.clear();
      });
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در افزودن برچسب',
      );
    }
  }

  OutlineInputBorder _inputBorder({Color? color, double width = 1.2}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(width: width, color: color ?? context.outline),
      );

  InputDecoration _inputDecoration({
    String? hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: _kFont,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: context.onSurfaceVariant.withValues(alpha: 0.9),
      ),
      prefixText: prefixText,
      prefixStyle: TextStyle(
        fontFamily: _kFont,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: context.onSurfaceVariant,
      ),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: 18, color: context.primary500),
      prefixIconConstraints: const BoxConstraints(minWidth: 46),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(minWidth: 44),
      filled: true,
      fillColor: context.studioSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: _inputBorder(),
      focusedBorder: _inputBorder(color: context.primary500, width: 1.6),
      errorBorder: _inputBorder(color: context.error),
      focusedErrorBorder: _inputBorder(color: context.error, width: 1.6),
      border: _inputBorder(),
    );
  }

  Widget _fieldLabel(String text, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            height: 1.4,
            color: _titleInk,
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(
            hint,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              height: 1.5,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Color get _titleInk =>
      Theme.of(context).brightness == Brightness.dark
          ? context.onSurface
          : context.studioInk;

  /// هدر سکشن داخل کارت — هم‌سبک ایجاد خبر
  Widget _sectionHeader({
    required String title,
    required IconData icon,
    int? step,
    String? subtitle,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: context.primary500.withValues(alpha: 0.06),
        border: Border(
          bottom: BorderSide(color: context.outline.withValues(alpha: 0.85)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.primary500,
              borderRadius: BorderRadius.circular(12),
            ),
            child: step != null
                ? Text(
                    _studioStep(step),
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: context.onPrimary,
                    ),
                  )
                : Icon(icon, size: 18, color: context.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: context.primary500),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _titleInk,
                        ),
                      ),
                    ),
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  /// کارت استودیو — مثل `_sectionShell` ایجاد خبر
  Widget _formCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.outline.withValues(alpha: 0.9)),
      ),
      child: child,
    );
  }

  Widget _formCardBody({required Widget child}) {
    final isMobile = MediaQuery.sizeOf(context).width < _kMobileBreak;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 14 : 18,
        18,
        isMobile ? 14 : 18,
        isMobile ? 16 : 20,
      ),
      child: child,
    );
  }

  /// ردیف فیلدهای واکنش‌گرا — زیر ۶۴۰px ستونی
  Widget _responsiveFields(List<Widget> fields, {double gap = 16}) {
    if (fields.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < _kMobileBreak;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < fields.length; i++) ...[
                if (i > 0) SizedBox(height: gap),
                fields[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < fields.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(child: fields[i]),
            ],
          ],
        );
      },
    );
  }

  /// Dropdown استاندارد — Height 56، Radius 14
  /// مقدار null با placeholder نمایش داده می‌شود (value خارج از items نباشد)
  Widget _dropdownField({
    required String label,
    String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String errorText = '',
    bool loading = false,
    String? placeholder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: loading ? null : value,
          isExpanded: true,
          dropdownColor: context.popupBackground,
          borderRadius: BorderRadius.circular(14),
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: context.onSurface,
          ),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: context.onSurfaceVariant,
          ),
          hint: loading
              ? Text(
                  'در حال بارگذاری…',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 14,
                    color: context.onSurfaceVariant,
                  ),
                )
              : (value == null && placeholder != null
                    ? Text(
                        placeholder,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 14,
                          color: context.onSurfaceVariant,
                        ),
                      )
                    : null),
          decoration: _inputDecoration().copyWith(
            errorText: errorText.isEmpty ? null : errorText,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 15,
                      color: context.onSurface,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  /// مرز ساده برای Dropzone ها و دکمه‌های افزودن (بدون CustomPaint)
  Widget _dashedBorder({
    required Widget child,
    double radius = 14,
    Color? color,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: color ?? context.divider,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }

  // ── build — دقیقاً هم‌چیدمان ایجاد خبر ───────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.sizeOf(context).width < _kDesktopBreak;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: context.scaffoldBackground,
        body: _st.initialLoading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _st.formKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // موبایل: هدر استودیو حذف — مثل ایجاد خبر فقط کارت داخل اسکرول
                    if (!isMobile) _buildPageHeader(isDark),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 14 : 20,
                          isMobile ? 12 : 16,
                          isMobile ? 14 : 20,
                          isMobile ? 16 : 20,
                        ),
                        child: isMobile
                            ? _buildMobileBody()
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // ریل کناری — عین ایجاد خبر (اولین ستون RTL = راست صفحه)
                                  SizedBox(
                                    width: 340,
                                    child: _buildSettingsRail(),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      physics: const BouncingScrollPhysics(),
                                      child: _buildMainColumn(
                                        showActions: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMobileBody() {
    final editing = _st.hasCourseId;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: 20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editing ? 'ویرایش دوره' : 'ایجاد دوره جدید',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildSettingsRail(scrollable: true),
          const SizedBox(height: 16),
          _buildMainColumn(showActions: false),
          const SizedBox(height: 18),
          _buildBottomActions(compact: true),
        ],
      ),
    );
  }

  // ── هدر استودیو — کپی ساختاری ایجاد خبر ───────────────────────

  Widget _buildPageHeader(bool isDark) {
    final editing = _st.hasCourseId;
    final live = _st.isActive;
    final isMobile = MediaQuery.sizeOf(context).width < _kDesktopBreak;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? context.surfaceContainerHigh : null,
        gradient: isDark
            ? null
            : LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  context.cardBackground,
                  context.primary50,
                  context.primary100,
                ],
              ),
        border: isDark
            ? null
            : Border(
                bottom: BorderSide(color: context.outline.withValues(alpha: 0.7)),
              ),
      ),
      padding: EdgeInsets.fromLTRB(
        isMobile ? 14 : 24,
        isMobile ? 10 : 18,
        isMobile ? 14 : 24,
        isMobile ? 10 : 18,
      ),
      child: Row(
        children: [
          Container(
            width: isMobile ? 36 : 52,
            height: isMobile ? 36 : 52,
            decoration: BoxDecoration(
              color: context.primary50,
              borderRadius: BorderRadius.circular(isMobile ? 10 : 14),
              border: Border.all(
                color: context.primary200.withValues(alpha: 0.55),
              ),
            ),
            child: Icon(
              editing ? Icons.edit_note_rounded : Icons.school_rounded,
              size: isMobile ? 20 : 28,
              color: context.primary500,
            ),
          ),
          SizedBox(width: isMobile ? 10 : 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        editing ? 'ویرایش دوره' : 'ایجاد دوره جدید',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: isMobile ? 16 : 24,
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: 8),
                      _statusChip(
                        label: live ? 'آماده انتشار' : 'پیش‌نویس',
                        tone: live ? context.success : context.warning,
                      ),
                    ],
                  ],
                ),
                if (!isMobile) ...[
                  const SizedBox(height: 4),
                  Text(
                    editing
                        ? 'استودیوی ویرایش — محتوا، رسانه و زمان‌بندی در یک نگاه'
                        : 'استودیوی دوره — از عنوان تا تصویر شاخص، حرفه‌ای بسازید و منتشر کنید',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _buildBackButton(),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    final compact = MediaQuery.sizeOf(context).width < _kDesktopBreak;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: context.primary50,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              router.go('/course/courses');
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: compact ? 36 : 42,
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: compact ? 10 : 16,
            ),
            decoration: BoxDecoration(
              border: Border.all(
                color: context.primary200.withValues(alpha: 0.65),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: context.primary500,
                ),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  Text(
                    'بازگشت',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.primary700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusChip({required String label, required Color tone}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.95),
        ),
      ),
    );
  }

  /// ریل کناری — عین «تنظیمات انتشار» ایجاد خبر
  Widget _buildSettingsRail({bool scrollable = false}) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildActiveToggleCard(),
        const SizedBox(height: 16),
        _buildDatesCard(embeddedInRail: true),
        const SizedBox(height: 16),
        _buildMediaCard(),
        const SizedBox(height: 16),
        _buildAttachmentsCard(),
        const SizedBox(height: 16),
        _buildCoursePreviewCard(),
      ],
    );

    final rail = Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  context.cardBackground,
                  context.primary50,
                  context.primary100,
                ],
              ),
              border: Border(
                bottom: BorderSide(color: context.outline.withValues(alpha: 0.7)),
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 20, color: context.primary500),
                const SizedBox(width: 8),
                Text(
                  'تنظیمات انتشار',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (scrollable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: body,
            )
          else
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                physics: const BouncingScrollPhysics(),
                child: body,
              ),
            ),
        ],
      ),
    );

    return rail;
  }

  Widget _buildActiveToggleCard() {
    final on = _st.isActive;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: on
            ? context.primary500.withValues(alpha: 0.12)
            : context.surfaceContainerLow,
        border: Border.all(
          color: on
              ? context.primary500.withValues(alpha: 0.35)
              : context.outline,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'دوره فعال باشد',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _titleInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  on
                      ? 'در فهرست مدیریت و فروش در دسترس می‌ماند'
                      : 'موقتاً غیرفعال می‌ماند؛ انتشار جداگانه است',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 11.5,
                    color: context.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          _CourseStudioToggle(
            value: on,
            onChanged: (value) => setState(() => _st.isActive = value),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 📋 ستون فرم اصلی
  // ══════════════════════════════════════════════════════════════

  Widget _buildMainColumn({bool showActions = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildGeneralInfoCard(),
        const SizedBox(height: 16),
        _buildPricingCard(),
        const SizedBox(height: 16),
        _buildCurriculumCard(),
        if (showActions) ...[
          const SizedBox(height: 22),
          _buildBottomActions(),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  // ── Card ۱: اطلاعات کلی دوره ──────────────────────────────────

  Widget _buildGeneralInfoCard() {
    return _formCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: 'اطلاعات عمومی دوره',
            icon: Icons.menu_book_outlined,
            step: 1,
            subtitle: 'عنوان، شرح و نوع برگزاری را مشخص کنید',
          ),
          _formCardBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          // عنوان دوره
          _fieldLabel('عنوان دوره', hint: 'نامی جذاب و واضح برای کارت دوره'),
          const SizedBox(height: 10),
          TextFormField(
            controller: _st.titleCtrl,
            onChanged: (_) {
              _st.clearServerError('title');
              setState(() {});
            },
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.45,
              color: context.onSurface,
            ),
            decoration: _inputDecoration(hint: 'مثال: دوره جامع انتخاب همسر')
                .copyWith(
                  errorText: _st.titleError.isEmpty ? null : _st.titleError,
                ),
            validator: _st.requiredValidator('لطفاً عنوان دوره را وارد کنید'),
          ),

          const SizedBox(height: 22),

          // توضیح کوتاه
          _fieldLabel(
            'توضیح کوتاه',
            hint: 'حداکثر ۲۰۰ کاراکتر — برای کارت و نتایج جستجو',
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _st.shortDescCtrl,
            onChanged: (_) => setState(() {}),
            maxLength: 200,
            minLines: 2,
            maxLines: 3,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: context.onSurface,
            ),
            decoration: _inputDecoration(
              hint: 'خلاصه‌ای کوتاه از دوره برای نمایش در کارت دوره...',
            ).copyWith(counter: null),
            buildCounter:
                (
                  context, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) {
                  final ratio = currentLength / (maxLength ?? 200);
                  return Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ratio > 0.9
                            ? context.warning.withValues(alpha: 0.12)
                            : context.primary50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${currentLength.toString().toPersianDigit()} / '
                        '${(maxLength ?? 200).toString().toPersianDigit()}',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ratio > 0.9
                              ? context.warning
                              : context.primary600,
                        ),
                      ),
                    ),
                  );
                },
          ),

          const SizedBox(height: 22),

          // توضیحات کامل — Rich Editor
          _fieldLabel(
            'توضیحات کامل',
            hint: 'جزئیات، سرفصل کلی و آنچه یادگیرنده به دست می‌آورد',
          ),
          const SizedBox(height: 10),
          _buildRichEditor(),
          if (_st.descriptionError.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _st.descriptionError,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12,
                color: context.error,
              ),
            ),
          ],

          const SizedBox(height: 28),

          // انتخاب نوع دوره — کارت‌های ثابت
          _fieldLabel('نوع دوره', hint: 'نحوه برگزاری را انتخاب کنید'),
          const SizedBox(height: 12),
          if (_st.initialLoading && _st.courseTypes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = _typeCards;
                final perRow = constraints.maxWidth >= 900
                    ? 3
                    : (constraints.maxWidth >= 560 ? 2 : 1);
                final rows = <Widget>[];
                for (var start = 0; start < cards.length; start += perRow) {
                  final slice = cards.sublist(
                    start,
                    (start + perRow).clamp(0, cards.length),
                  );
                  rows.add(
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < slice.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: _buildTypeCard(
                              label: slice[i].$2,
                              icon: slice[i].$3,
                              selected: _st.selectedCourseType?.code ==
                                      slice[i].$1.code ||
                                  _st.selectedCourseType?.type ==
                                      slice[i].$1.type ||
                                  (_st.selectedCourseType?.id != null &&
                                      _st.selectedCourseType!.id > 0 &&
                                      _st.selectedCourseType?.id ==
                                          slice[i].$1.id),
                              onTap: () => setState(() {
                                _st.selectedCourseType = slice[i].$1;
                                _st.selectedTypeIndex = start + i;
                                _st.clearServerError('course_type');
                                _st.clearServerError('meeting_link');
                                _st.clearServerError('address');
                                _st.clearServerError('capacity');
                              }),
                            ),
                          ),
                        ],
                        // پر کردن ستون‌های خالی ردیف آخر
                        for (var j = slice.length; j < perRow; j++) ...[
                          const SizedBox(width: 12),
                          const Expanded(child: SizedBox()),
                        ],
                      ],
                    ),
                  );
                  if (start + perRow < cards.length) {
                    rows.add(const SizedBox(height: 12));
                  }
                }
                return Column(children: rows);
              },
            ),
          if (_st.courseTypeError.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _st.courseTypeError,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12,
                color: context.error,
              ),
            ),
          ],

          // فیلدهای وابسته به نوع: لینک / آدرس
          if (_st.typeSelected &&
              (_st.linkRequired || _st.addressRequired)) ...[
            const SizedBox(height: 24),
            if (_st.linkRequired) ...[
              _textField(
                label: _st.typeCode == 'webinar' ||
                        _st.typeCode == 'hybrid_webinar'
                    ? 'لینک وبینار / جلسه'
                    : 'لینک دسترسی به محتوا',
                controller: _st.meetingLinkCtrl,
                hint: 'مثال: https://skyroom.online/...',
                errorText: _st.meetingLinkError,
                onChanged: () =>
                    setState(() => _st.clearServerError('meeting_link')),
                validator: (v) {
                  if (!_st.linkRequired) return null;
                  if ((v ?? '').trim().isEmpty) {
                    return 'برای این نوع دوره، لینک الزامی است';
                  }
                  return null;
                },
              ),
              if (_st.addressRequired) const SizedBox(height: 18),
            ],
            if (_st.addressRequired)
              _textField(
                label: 'آدرس محل برگزاری',
                controller: _st.addressCtrl,
                hint: 'مثال: تهران، خیابان ...، سالن ...',
                errorText: _st.addressError,
                onChanged: () =>
                    setState(() => _st.clearServerError('address')),
                validator: (v) {
                  if (!_st.addressRequired) return null;
                  if ((v ?? '').trim().isEmpty) {
                    return 'برای این نوع دوره، آدرس الزامی است';
                  }
                  return null;
                },
              ),
          ],

          const SizedBox(height: 28),

          // دسته‌بندی — پیکر جستجوپذیر با نمایش سلسله‌مراتبی (تا ۳ سطح)
          // (API هر دسته را سطح‌بالا هم می‌آورد؛ فقط ریشه‌ها به پیکر داده
          // می‌شود تا هر دسته دقیقاً یک‌بار در درخت دیده شود)
          _CategoryPickerField(
            label: 'دسته‌بندی',
            roots: _st.courseCategories
                .where((c) => c.parent == null)
                .toList(growable: false),
            selectedId: _st.selectedCategoryId,
            placeholder: 'انتخاب نشده',
            loading: _st.initialLoading && _st.courseCategories.isEmpty,
            errorText: _st.categoryError,
            onChanged: (id) => setState(() {
              _st.selectedCategoryId = id;
              _st.clearServerError('category');
            }),
          ),

          const SizedBox(height: 24),

          // مدرس ≠ سازنده پنل؛ باید صریحاً از تب مدرسین اضافه شود
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.primary500.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: context.primary500.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: context.primary500,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'نکته: ',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _titleInk,
                          ),
                        ),
                        TextSpan(
                          text:
                              'مدرس دوره را خودتان از «مدیریت سرفصل ← مدرسین» انتخاب کنید '
                              '(مدرس اصلی / دستیار). سازندهٔ دوره در پنل به‌صورت خودکار '
                              'مدرس نمی‌شود. برای انتشار حداقل یک مدرس لازم است؛ '
                              'اگر دوره هنوز ذخیره نشده، مدرس‌های انتخاب‌شده همراه ذخیره ثبت می‌شوند.',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 13.5,
                            height: 1.75,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // سطح دوره
          _dropdownField(
            label: 'سطح دوره',
            value: _st.level,
            items: [for (final (_, label) in _kLevels) label],
            onChanged: (v) => setState(() => _st.level = v ?? _st.level),
          ),

          const SizedBox(height: 24),

          // برچسب‌ها — اینپوت تگ (Enter برای افزودن + پیشنهاد از برچسب‌های قبلی)
          _fieldLabel('برچسب‌ها'),
          const SizedBox(height: 10),
          _TagInputField(
            controller: _st.tagCtrl,
            suggestions: _st.allTags
                .where((t) => !_st.selectedTags.any((s) => s.id == t.id))
                .toList(),
            onAdd: _addTag,
          ),
          // چیپ‌های برچسب‌های انتخاب‌شده
          if (_st.selectedTags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in _st.selectedTags)
                  InputChip(
                    label: Text(
                      tag.name,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onDeleted: () =>
                        setState(() => _st.selectedTags.remove(tag)),
                    deleteIcon: const Icon(Icons.close_rounded, size: 14),
                  ),
              ],
            ),
          ],
          if (_addingTag)
            const Padding(
              padding: EdgeInsetsDirectional.only(top: 10),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// کارت انتخاب نوع دوره — تایل مدرن با آیکون و حالت انتخاب
  Widget _buildTypeCard({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: selected
                ? context.primary500.withValues(alpha: 0.12)
                : context.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? context.primary500
                  : context.outlineVariant.withValues(alpha: 0.8),
              width: selected ? 1.8 : 1.1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected
                      ? context.primary500
                      : context.primary500.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected
                      ? context.onPrimary
                      : context.primary500,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 14.5,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                    height: 1.35,
                    color: selected
                        ? context.primary600
                        : context.onSurface,
                  ),
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: selected ? 1 : 0,
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: context.primary500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Rich Editor — Toolbar بالا + Textarea، Height 230
  Widget _buildRichEditor() {
    // همان ادیتور مشترک «ایجاد خبر» (flutter_quill) — خروجی HTML
    return BlogQuillEditor(
      // کلید وابسته به هویدریشن: در حالت ویرایش پس از دریافت دوره،
      // استیت ادیتور بازسازی می‌شود و initialHtml (توضیحات API) بارگذاری می‌گردد
      key: ValueKey(
        'desc-editor-${widget.courseId ?? 'new'}-${_st.initialLoading}',
      ),
      initialHtml: _initialDescriptionHtml,
      height: 320,
      errorText: _st.descriptionError.isEmpty ? null : _st.descriptionError,
      onChanged: (html) {
        _st.fullDescCtrl.text = html;
        if (_st.serverErrors.containsKey('description')) {
          setState(() => _st.clearServerError('description'));
        }
      },
    );
  }

  // ── Card ۲: قیمت و ثبت نام ────────────────────────────────────

  Widget _buildPricingCard() {
    return _formCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: 'قیمت و ثبت‌نام',
            icon: Icons.payments_outlined,
            step: 2,
            subtitle: 'مدل قیمت‌گذاری و قوانین دسترسی به جلسات',
          ),
          _formCardBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          // Segmented: رایگان / پرداختی
          _pricingSegment(),

          const SizedBox(height: 16),

          _settingTile(
            title: 'قفل ترتیبی جلسات',
            subtitle:
                'هر جلسه فقط پس از تکمیل جلسهٔ قبلی برای یادگیرنده باز می‌شود.',
            value: _st.unlockSequentially,
            onChanged: (v) => setState(() => _st.unlockSequentially = v),
            icon: Icons.lock_clock_outlined,
          ),

          const SizedBox(height: 22),

          // فیلدهای مرتبط با نوع دوره و وضعیت رایگان بودن
          Builder(
            builder: (context) {
              final fields = <Widget>[
                if (_st.capacityRequired && !_st.isFree)
                  _numberField(
                    label: 'ظرفیت دوره',
                    controller: _st.capacityCtrl,
                    hint: 'مثال: ۵۰',
                    errorText: _st.capacityError,
                    onChanged: () =>
                        setState(() => _st.clearServerError('capacity')),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) {
                        return 'برای این نوع دوره، ظرفیت الزامی است';
                      }
                      final n = int.tryParse(_toEnglishDigits(t));
                      if (n == null || n <= 0) return 'عدد نامعتبر';
                      return null;
                    },
                  ),
                if (!_st.isFree)
                  _numberField(
                    label: 'قیمت (تومان)',
                    controller: _st.priceCtrl,
                    hint: '۵۰۰,۰۰۰',
                    errorText: _st.priceError,
                    onChanged: () =>
                        setState(() => _st.clearServerError('price')),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return 'قیمت الزامی است';
                      final n = num.tryParse(_toEnglishDigits(t));
                      if (n == null || n <= 0) {
                        return 'قیمت باید بزرگ‌تر از صفر باشد';
                      }
                      return null;
                    },
                  ),
                _numberField(
                  label: 'مدت دوره (دقیقه)',
                  controller: _st.durationCtrl,
                  hint: 'مثال: ۲۴۰',
                  errorText: _st.durationError,
                  onChanged: () =>
                      setState(() => _st.clearServerError('duration')),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    final n = int.tryParse(_toEnglishDigits(t));
                    if (n == null || n < 0) return 'عدد نامعتبر';
                    return null;
                  },
                ),
              ];
              return _responsiveFields(fields, gap: 16);
            },
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pricingSegment() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.studioSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentChip(
              label: 'رایگان',
              icon: Icons.card_giftcard_rounded,
              selected: _st.isFree,
              onTap: () => setState(() => _st.isFree = true),
            ),
          ),
          Expanded(
            child: _segmentChip(
              label: 'پرداختی',
              icon: Icons.payments_outlined,
              selected: !_st.isFree,
              onTap: () => setState(() => _st.isFree = false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48,
          decoration: BoxDecoration(
            color: selected ? context.primary500 : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? context.onPrimary
                    : context.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? context.onPrimary
                      : context.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
  }) {
    return Material(
      color: value
          ? context.primary500.withValues(alpha: 0.06)
          : context.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: value
                      ? context.primary500.withValues(alpha: 0.14)
                      : context.cardBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: value
                      ? context.primary500
                      : context.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12,
                        height: 1.55,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _CourseStudioToggle(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    required String hint,
    String errorText = '',
    String? Function(String?)? validator,
    VoidCallback? onChanged,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          onChanged: (_) => onChanged?.call(),
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: context.onSurface,
          ),
          decoration: _inputDecoration(hint: hint).copyWith(
            errorText: errorText.isEmpty ? null : errorText,
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool enabled = true,
    Widget? suffix,
    String errorText = '',
    String? Function(String?)? validator,
    VoidCallback? onChanged,
    TextInputType keyboardType = TextInputType.number,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          // ارقام فارسی + جداکنندهٔ هزارگان؛ موقع ثبت با _toEnglishDigits نرمال می‌شود
          inputFormatters: keyboardType == TextInputType.number
              ? const [PersianGroupedDigitsInputFormatter()]
              : null,
          onChanged: (_) => onChanged?.call(),
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: context.onSurface,
          ),
          decoration: _inputDecoration(hint: hint, suffixIcon: suffix).copyWith(
            filled: !enabled,
            fillColor: enabled
                ? context.studioSoft
                : context.studioSoft.withValues(alpha: 0.5),
            errorText: errorText.isEmpty ? null : errorText,
          ),
          validator: validator,
        ),
      ],
    );
  }

  // ── تاریخ‌ها (داخل ریل تنظیمات — مثل ایجاد خبر) ───────────────

  Widget _buildDatesCard({bool embeddedInRail = false}) {
    final dateFields = <Widget>[
      MatchmakingDateField(
        label: 'تاریخ انتشار',
        icon: Icons.publish_rounded,
        value: _st.publishDate,
        includeTime: true,
        onChanged: (dt) => setState(() {
          _st.publishDate = dt;
          _st.publishDateText = _jalaliText(dt.toJalali());
          _st.clearServerError('publish_at');
        }),
      ),
      if (_st.typeSelected && _st.isScheduledType)
        MatchmakingDateField(
          label: 'تاریخ شروع',
          icon: Icons.event_rounded,
          value: _st.startDate,
          includeTime: true,
          onChanged: (dt) => setState(() {
            _st.startDate = dt;
            _st.startDateText = _jalaliText(dt.toJalali());
            _st.clearServerError('start_at');
          }),
        ),
      MatchmakingDateField(
        label: 'تاریخ انقضا',
        icon: Icons.event_available_rounded,
        value: _st.endDate,
        includeTime: true,
        onChanged: (dt) => setState(() {
          _st.endDate = dt;
          _st.endDateText = _jalaliText(dt.toJalali());
          _st.clearServerError('end_at');
        }),
      ),
    ];

    final errors = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_st.publishAtError.isNotEmpty ||
            _st.startAtError.isNotEmpty ||
            _st.endAtError.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final e in [
            _st.publishAtError,
            _st.startAtError,
            _st.endAtError,
          ])
            if (e.isNotEmpty)
              Text(
                e,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 12,
                  color: context.error,
                ),
              ),
        ],
      ],
    );

    if (embeddedInRail) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < dateFields.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            dateFields[i],
          ],
          errors,
        ],
      );
    }

    return _formCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: 'زمان‌بندی',
            icon: Icons.calendar_month_outlined,
            step: 3,
            subtitle: 'انتشار، شروع و انقضای دسترسی به دوره',
          ),
          _formCardBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _responsiveFields(dateFields, gap: 16),
                errors,
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Card ۴: سرفصل‌ها و جلسات (داده واقعی API — §۸: پس از ساخت دوره) ──

  Widget _buildCurriculumCard() {
    final nodes = _st.hasCourseId ? _st.syllabus : _st.pendingSyllabus;

    return _formCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: 'سرفصل‌ها و جلسات',
            icon: Icons.format_list_bulleted_rounded,
                  step: 3,
                  subtitle: 'ساختار یادگیری دوره را بچینید',
            trailing: Material(
              color: context.primary500.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _openSyllabusManager,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: context.primary500,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'مدیریت',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.primary500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _formCardBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          if (_st.syllabusError.isNotEmpty) ...[
            Text(
              _st.syllabusError,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.error,
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (nodes.isEmpty)
            _dashedBorder(
              radius: 14,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openSyllabusManager,
                  child: Container(
                    height: 110,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 22,
                          color: context.primary500,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'هنوز سرفصلی ثبت نشده — برای افزودن کلیک کنید',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: context.primary500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            for (var si = 0; si < nodes.length; si++) ...[
              if (si > 0) const SizedBox(height: 14),
              _buildSectionRow(nodes[si], si),
            ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ردیف بخش سرفصل (داده واقعی از /course/courses/{id}/syllabus/)
  Widget _buildSectionRow(SyllabusNode section, int index) {
    final bool expanded = _st.expandedSections.contains(section.id);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => setState(() {
                if (expanded) {
                  _st.expandedSections.remove(section.id);
                } else {
                  _st.expandedSections.add(section.id);
                }
              }),
              child: Container(
                height: 64,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.surfaceContainerLowest,
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(15),
                    bottom: Radius.circular(expanded ? 0 : 15),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.primary500.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        (index + 1).toString().toPersianDigit(),
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: context.primary500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.cardBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${section.children.length.toString().toPersianDigit()} جلسه',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (var li = 0; li < section.children.length; li++) ...[
                    if (li > 0) const SizedBox(height: 10),
                    _buildLessonRow(section.children[li]),
                  ],
                  if (section.children.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'این بخش جلسه‌ای ندارد',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12.5,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLessonRow(SyllabusNode lesson) {
    return Container(
      height: 60,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outline),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              lesson.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: context.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_rounded, size: 15),
                const SizedBox(width: 6),
                Text(
                  lesson.duration != null && lesson.duration! > 0
                      ? '${_faNumLocal(lesson.duration!)} دقیقه'
                      : '—',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.primary500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (lesson.isPreview)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'پیش‌نمایش',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.success,
                ),
              ),
            ),
          if (lesson.files.isNotEmpty) ...[
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.insert_drive_file_outlined,
                  size: 15,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(width: 3),
                Text(
                  _faNumLocal(lesson.files.length),
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _faNumLocal(Object value) {
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    final digits = value.toString();
    final buffer = StringBuffer();
    for (final ch in digits.runes) {
      final c = String.fromCharCode(ch);
      buffer.write(int.tryParse(c) != null ? fa[int.parse(c)] : c);
    }
    return buffer.toString();
  }

  // ── ردیف پایانی: ذخیره پیش‌نویس / انتشار دوره ────────────────

  Widget _buildBottomActions({bool compact = false}) {
    final editing = _st.hasCourseId;
    // باگ ۳۸ — پیش‌نویسِ ذخیره‌شده (رد انتشار به‌خاطر سرفصل) دکمهٔ انتشار را نگه می‌دارد.
    final offerPublish = !_st.isPublishedCourse;
    final publishBtn = _atelierPrimaryButton(
      label: _saving ? 'در حال انتشار…' : 'انتشار دوره',
      icon: Icons.send_rounded,
      onTap: _saving ? null : _publish,
      expanded: compact,
    );
    final saveBtn = _atelierOutlineButton(
      label: _saving
          ? 'در حال ذخیره…'
          : (editing
              ? (compact ? 'ذخیره' : 'ذخیرهٔ ویرایش')
              : (compact ? 'پیش‌نویس' : 'ذخیره پیش‌نویس')),
      icon: Icons.save_outlined,
      onTap: _saving ? null : () => _saveDraft(),
      expanded: compact,
    );
    final savePrimary = _atelierPrimaryButton(
      label: _saving ? 'در حال ذخیره…' : 'ذخیرهٔ ویرایش',
      icon: Icons.save_outlined,
      onTap: _saving ? null : _saveDraft,
      expanded: true,
    );

    if (!offerPublish) {
      return savePrimary;
    }

    if (compact) {
      return Row(
        children: [
          Expanded(child: saveBtn),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: publishBtn),
        ],
      );
    }

    return Row(
      children: [
        publishBtn,
        const SizedBox(width: 12),
        saveBtn,
        const Spacer(),
      ],
    );
  }

  Widget _atelierPrimaryButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool expanded = false,
  }) {
    final child = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        borderRadius: BorderRadius.circular(14),
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            height: 52,
            width: expanded ? null : 220,
            decoration: BoxDecoration(
              color: context.primary500,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_saving)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: context.onPrimary,
                    ),
                  )
                else
                  Icon(icon, size: 18, color: context.onPrimary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: context.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return expanded ? child : child;
  }

  Widget _atelierOutlineButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool expanded = false,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: context.studioSoft,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 52,
            width: expanded ? null : 200,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.outline),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: context.studioInkMid),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _titleInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _publish() async {
    if (_saving) return;
    final ok = _st.formKey.currentState?.validate() ?? false;
    if (!ok) {
      _snack('لطفاً خطاهای فرم را برطرف کنید.', error: true);
      return;
    }
    if (!BlogHtmlDocument.hasContent(_st.fullDescCtrl.text)) {
      setState(
        () => _st.serverErrors['description'] = 'توضیحات کامل دوره الزامی است',
      );
      _snack('توضیحات کامل دوره را وارد کنید.', error: true);
      return;
    }
    if (_st.selectedCourseType == null) {
      setState(
        () => _st.serverErrors['course_type'] =
            'برای ادامه، نوع دوره را از کارت‌ها یا لیست انتخاب کنید',
      );
      _snack('نوع دوره را انتخاب کنید.', error: true);
      return;
    }
    // اعتبارسنجی UI مطابق Contract بک‌اند
    if (!_st.isFree) {
      final price = num.tryParse(_priceValue);
      if (price == null || price <= 0) {
        _snack(
          'برای دوره پرداختی، قیمت باید بزرگ‌تر از صفر باشد.',
          error: true,
        );
        return;
      }
    }
    if (_st.capacityRequired && !_st.isFree && _capacityValue == null) {
      _snack('برای این نوع دوره، تعیین ظرفیت الزامی است.', error: true);
      return;
    }
    if (_st.linkRequired && _st.meetingLinkCtrl.text.trim().isEmpty) {
      setState(
        () => _st.serverErrors['meeting_link'] =
            'برای این نوع دوره، لینک الزامی است',
      );
      _snack('لینک دوره را وارد کنید.', error: true);
      return;
    }
    if (_st.addressRequired && _st.addressCtrl.text.trim().isEmpty) {
      setState(
        () => _st.serverErrors['address'] =
            'برای این نوع دوره، آدرس الزامی است',
      );
      _snack('آدرس محل برگزاری را وارد کنید.', error: true);
      return;
    }
    final start = _st.startDate;
    final end = _st.endDate;
    if (start != null &&
        start.difference(DateTime.now()).inDays < -1 &&
        !_st.hasCourseId) {
      _snack('تاریخ شروع نمی‌تواند در گذشته باشد.', error: true);
      return;
    }
    if (start != null && end != null && end.isBefore(start)) {
      _snack('تاریخ پایان نمی‌تواند قبل از تاریخ شروع باشد.', error: true);
      return;
    }

    setState(() {
      _saving = true;
      _st.serverErrors.clear();
    });

    await _draftAutosave.flush();

    // ۱) ذخیره (ایجاد/به‌روزرسانی) — ۲) اکشن publish
    final saved = await _persistCourse();
    if (!mounted) return;
    if (saved['success'] != true) {
      _applyServerErrors(saved);
      setState(() => _saving = false);
      return;
    }
    final course = saved['data'] as Course;
    _st.editCourseId = course.id;
    await _clearLocalDraft();
    await _flushPendingFiles(course.id);
    await _flushPendingSyllabus(course.id);
    await _flushPendingInstructors(course.id);
    if (!mounted) return;

    final result = await _service.publishCourse(
      course.id,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      final message = result['message']?.toString();
      _snack(
        message?.isNotEmpty == true ? message! : 'دوره با موفقیت منتشر شد.',
      );
      await _clearLocalDraft();
      await _refetchCourse(course.id);
      notifyCourseManagementListChanged();
      if (mounted) context.go('/course/courses');
    } else {
      final errors = result['errors'];
      _snack(_fail(result, fallback: 'خطا در انتشار دوره'), error: true);
      // publish گاه به دلیل نبود سرفصل رد می‌شود — همان‌جا ادامه دهیم
      if (errors is Map && errors.containsKey('syllabus')) {
        _openSyllabusManager();
      }
    }
  }

  Future<void> _saveDraft() async {
    if (_saving) return;
    final ok = _st.formKey.currentState?.validate() ?? false;
    if (!ok) {
      _snack('لطفاً خطاهای فرم را برطرف کنید.', error: true);
      return;
    }
    if (!BlogHtmlDocument.hasContent(_st.fullDescCtrl.text)) {
      setState(
        () => _st.serverErrors['description'] = 'توضیحات کامل دوره الزامی است',
      );
      _snack('توضیحات کامل دوره را وارد کنید.', error: true);
      return;
    }
    if (_st.selectedCourseType == null) {
      setState(
        () => _st.serverErrors['course_type'] =
            'برای ادامه، نوع دوره را از کارت‌ها یا لیست انتخاب کنید',
      );
      _snack('نوع دوره را انتخاب کنید.', error: true);
      return;
    }
    if (_st.linkRequired && _st.meetingLinkCtrl.text.trim().isEmpty) {
      setState(
        () => _st.serverErrors['meeting_link'] =
            'برای این نوع دوره، لینک الزامی است',
      );
      _snack('لینک دوره را وارد کنید.', error: true);
      return;
    }
    if (_st.addressRequired && _st.addressCtrl.text.trim().isEmpty) {
      setState(
        () => _st.serverErrors['address'] =
            'برای این نوع دوره، آدرس الزامی است',
      );
      _snack('آدرس محل برگزاری را وارد کنید.', error: true);
      return;
    }
    setState(() {
      _saving = true;
      _st.serverErrors.clear();
    });

    await _draftAutosave.flush();
    final result = await _persistCourse();
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      final course = result['data'] as Course;
      final isNew = widget.courseId == null && course.id != _st.editCourseId;
      _st.editCourseId = course.id;
      await _clearLocalDraft();
      await _flushPendingFiles(course.id);
      await _flushPendingSyllabus(course.id);
      await _flushPendingInstructors(course.id);
      if (!mounted) return;
      await _refetchCourse(course.id);
      if (!mounted) return;
      notifyCourseManagementListChanged();
      final message = result['message']?.toString();
      _snack(
        message?.isNotEmpty == true
            ? message!
            : (isNew
                  ? 'دوره ساخته شد و فایل‌های انتخابی آپلود شدند؛ اکنون می‌توانید '
                        'سرفصل اضافه کنید.'
                  : 'دوره به‌روزرسانی شد.'),
      );
    } else {
      _applyServerErrors(result);
    }
  }

  /// خوانش مجدد دوره از بک‌اند (source of truth)
  Future<void> _refetchCourse(int courseId) async {
    final fresh = await _service.getCourse(
      courseId,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (fresh['success'] == true) {
      final course = fresh['data'] as Course;
      setState(() {
        _st.isPublishedCourse = course.isPublished;
        _st.serverCoverUrl = course.coverImage;
        _st.serverIntroVideoUrl = course.introVideo;
        _st.serverIntroThumbUrl = course.introVideoThumbnail;
        _st.coverImage = null;
        _st.introVideo = null;
        _st.introVideoThumbnail = null;
        _st.clearCoverImage = false;
        _st.clearIntroVideo = false;
        _st.clearIntroVideoThumbnail = false;
        _st.serverErrors.clear();
      });
    }
  }

  /// نگاشت خطاهای field-level بک‌اند به فیلدها + Toast برای بقیه
  void _applyServerErrors(Map<String, dynamic> result) {
    final errors = result['errors'];
    if (errors is Map<String, dynamic> && errors.isNotEmpty) {
      final fieldKeys = {
        'title',
        'summary',
        'description',
        'cover_image',
        'intro_video',
        'intro_video_thumbnail',
        'intro_video_duration',
        'category',
        'course_type',
        'level',
        'duration',
        'capacity',
        'meeting_link',
        'address',
        'price',
        'start_at',
        'end_at',
        'publish_at',
        'tag_ids',
        'syllabus',
        'instructors',
        'non_field_errors',
      };
      final generic = <String>[];
      for (final entry in errors.entries) {
        final msg = entry.value is List && (entry.value as List).isNotEmpty
            ? (entry.value as List).first.toString()
            : entry.value.toString();
        if (fieldKeys.contains(entry.key) && entry.key != 'non_field_errors') {
          _st.serverErrors[entry.key] = msg;
        } else {
          generic.add(msg);
        }
      }
      if (generic.isNotEmpty) {
        ToastService().showErrorGlobal(generic.join(' — '));
      } else {
        ToastService().showErrorGlobal(
          _fail(result, fallback: 'اطلاعات فرم را بررسی کنید.'),
        );
      }
    } else {
      ToastService().showErrorGlobal(_fail(result));
    }
    setState(() {});
  }

  /// پیام واقعی API/Dio؛ رشتهٔ کلی «ارتباط با سرور» فقط وقتی متن دیگری نیست.
  String _fail(
    Map<String, dynamic> result, {
    String fallback = 'خطا در ذخیره دوره',
  }) {
    const generic = {
      'خطا در ارتباط با سرور',
      'خطای شبکه',
      'خطای ناشناخته',
      'خطا در عملیات',
      'خطا در انجام عملیات',
      'خطا در اعتبارسنجی داده‌ها',
      'عملیات با موفقیت انجام شد',
    };

    String? clean(Object? raw) {
      final text = raw?.toString().trim() ?? '';
      if (text.isEmpty || text == 'null') return null;
      return text;
    }

    String? fromErrors(Object? errors) {
      if (errors is List && errors.isNotEmpty) return clean(errors.first);
      if (errors is! Map) return null;
      for (final value in errors.values) {
        final nested = fromErrors(value) ?? clean(value);
        if (nested != null) return nested;
      }
      return null;
    }

    final field = fromErrors(result['errors']);
    final direct = clean(result['error']);
    if (field != null && (direct == null || generic.contains(direct))) {
      return field;
    }
    if (direct != null) return direct;
    return field ?? fallback;
  }

  String _levelValue() {
    for (final (value, label) in _kLevels) {
      if (label == _st.level) return value;
    }
    return 'beginner';
  }

  Map<String, dynamic> _formPayload() => {
    'title': _st.titleCtrl.text.trim(),
    'description': BlogHtmlDocument.normalizeForStorage(_st.fullDescCtrl.text),
    'summary': _st.shortDescCtrl.text.trim().isEmpty
        ? null
        : _st.shortDescCtrl.text.trim(),
    'courseType': (_st.selectedCourseType?.id != null &&
            _st.selectedCourseType!.id > 0)
        ? _st.selectedCourseType!.id
        : null,
    'courseTypeKey': _st.typeCode,
    'category': _st.selectedCategoryId,
    'level': _levelValue(),
    'duration': _durationValue ?? 0,
    'capacity': _capacityValue,
    'meetingLink': _st.linkRequired
        ? _st.meetingLinkCtrl.text.trim()
        : (_st.meetingLinkCtrl.text.trim().isEmpty
            ? null
            : _st.meetingLinkCtrl.text.trim()),
    'address': _st.addressRequired
        ? _st.addressCtrl.text.trim()
        : (_st.addressCtrl.text.trim().isEmpty
            ? null
            : _st.addressCtrl.text.trim()),
    'isFree': _st.isFree,
    'unlockSequentially': _st.unlockSequentially,
    'isActive': _st.isActive,
    'price': _priceValue,
    // UTC — رشتهٔ محلی بدون آفست در جنگو به‌عنوان UTC تفسیر می‌شود
    'startAtIso': _st.startDate?.toUtc().toIso8601String(),
    'endAtIso': _st.endDate?.toUtc().toIso8601String(),
    'publishAtIso': _st.publishDate?.toUtc().toIso8601String(),
    'tagIds': _st.selectedTags.map((t) => t.id).toList(),
    'introVideoDuration': _introVideoDurationValue,
    'coverImage': _st.coverImage,
    'introVideo': _st.introVideo,
    'introVideoThumbnail': _st.introVideoThumbnail,
    'clearCoverImage': _st.clearCoverImage,
    'clearIntroVideo': _st.clearIntroVideo,
    'clearIntroVideoThumbnail': _st.clearIntroVideoThumbnail,
  };

  /// اگر شناسه نوع هنوز از API نیامده، یک‌بار دیگر لیست انواع را می‌گیرد
  Future<int?> _resolveCourseTypeId(String? key, int? currentId) async {
    if (currentId != null && currentId > 0) return currentId;
    if (key == null || key.isEmpty) return null;
    final r = await _service.getAllCourseTypes(
      centerId: _centerId,
      regionId: _regionId,
    );
    if (r['success'] != true) return null;
    final types = (r['data'] as List? ?? const []).cast<CourseType>();
    final aligned = _alignStaticTypes(types);
    if (mounted) {
      setState(() {
        _st.courseTypes = aligned;
        final match = aligned
            .where(
              (t) =>
                  t.type.toLowerCase() == key || t.code.toLowerCase() == key,
            )
            .firstOrNull;
        if (match != null && match.id > 0) {
          _st.selectedCourseType = match;
        }
      });
    }
    final match = aligned
        .where(
          (t) => t.type.toLowerCase() == key || t.code.toLowerCase() == key,
        )
        .firstOrNull;
    return (match != null && match.id > 0) ? match.id : null;
  }

  /// ایجاد/به‌روزرسانی دوره از طریق سرویس LMS
  Future<Map<String, dynamic>> _persistCourse() async {
    final p = _formPayload();
    final typeId = await _resolveCourseTypeId(
      p['courseTypeKey'] as String?,
      p['courseType'] as int?,
    );
    if (typeId == null) {
      return <String, dynamic>{
        'success': false,
        'errors': <String, dynamic>{
          'course_type': <String>[
            'نوع دوره در سامانه یافت نشد؛ صفحه را تازه کنید و دوباره انتخاب کنید',
          ],
        },
      };
    }
    final isEdit = _st.editCourseId != null;
    if (isEdit) {
      return _service.updateCourse(
        id: _st.editCourseId!,
        title: p['title'] as String,
        summary: p['summary'] as String?,
        description: p['description'] as String,
        courseType: typeId,
        category: p['category'] as int?,
        clearCategory: p['category'] == null,
        level: p['level'] as String,
        duration: p['duration'] as int,
        capacity: p['capacity'] as int?,
        meetingLink: p['meetingLink'] as String?,
        address: p['address'] as String?,
        isFree: p['isFree'] as bool,
        price: p['price'] as String,
        unlockSequentially: p['unlockSequentially'] as bool,
        isActive: p['isActive'] as bool,
        startAtIso: p['startAtIso'] as String?,
        endAtIso: p['endAtIso'] as String?,
        publishAtIso: p['publishAtIso'] as String?,
        tagIds: p['tagIds'] as List<int>,
        introVideoDuration: p['introVideoDuration'] as int?,
        coverImage: p['coverImage'] as XFile?,
        introVideo: p['introVideo'] as XFile?,
        introVideoThumbnail: p['introVideoThumbnail'] as XFile?,
        clearCoverImage: p['clearCoverImage'] as bool? ?? false,
        clearIntroVideo: p['clearIntroVideo'] as bool? ?? false,
        clearIntroVideoThumbnail:
            p['clearIntroVideoThumbnail'] as bool? ?? false,
        centerId: _centerId,
        regionId: _regionId,
      );
    }
    return _service.createCourse(
      title: p['title'] as String,
      description: p['description'] as String,
      summary: p['summary'] as String?,
      courseType: typeId,
      category: p['category'] as int?,
      level: p['level'] as String,
      duration: p['duration'] as int,
      capacity: p['capacity'] as int?,
      meetingLink: p['meetingLink'] as String?,
      address: p['address'] as String?,
      isFree: p['isFree'] as bool,
      price: p['price'] as String,
      status: 'draft',
      unlockSequentially: p['unlockSequentially'] as bool,
      isActive: p['isActive'] as bool,
      startAtIso: p['startAtIso'] as String?,
      endAtIso: p['endAtIso'] as String?,
      publishAtIso: p['publishAtIso'] as String?,
      tagIds: p['tagIds'] as List<int>,
      introVideoDuration: p['introVideoDuration'] as int?,
      coverImage: p['coverImage'] as XFile?,
      introVideo: p['introVideo'] as XFile?,
      introVideoThumbnail: p['introVideoThumbnail'] as XFile?,
      centerId: _centerId,
      regionId: _regionId,
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 👁 ستون پیش‌نمایش (340px)
  // ══════════════════════════════════════════════════════════════

  /// بلوک داخل ریل تنظیمات — بدون کارت تو‌در‌تو (ریل خودش باکس است)
  Widget _previewCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );
  }

  // ── کارت ۱: استودیو رسانه ───────────────────────────────────

  Widget _buildMediaCard() {
    final localCover = _st.coverImage;
    final videoName = _st.introVideo?.name;
    final thumbName = _st.introVideoThumbnail?.name;
    final serverVideo = _st.serverIntroVideoUrl;
    final serverThumb = _st.serverIntroThumbUrl;
    final hasCover = localCover != null ||
        MediaUrl.resolve(_st.serverCoverUrl) != null;
    final hasIntroVideo = videoName != null ||
        (serverVideo != null && serverVideo.isNotEmpty);
    final hasIntroThumb = thumbName != null ||
        (serverThumb != null && serverThumb.isNotEmpty);

    return _previewCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // صحنه کاور سینمایی
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GestureDetector(
              onTap: _pickCover,
              child: SizedBox(
                height: 200,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _coverPreview(),
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.28),
                      ),
                    ),
                    PositionedDirectional(
                      top: 14,
                      start: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Text(
                          localCover != null
                              ? 'آماده آپلود'
                              : (hasCover ? 'کاور فعلی' : 'بدون کاور'),
                          style: const TextStyle(
                            fontFamily: _kFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      bottom: 16,
                      start: 16,
                      end: 16,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'کاور دوره',
                                  style: TextStyle(
                                    fontFamily: _kFont,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'نسبت پیشنهادی ۱۶:۹ — کیفیت بالا',
                                  style: TextStyle(
                                    fontFamily: _kFont,
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _mediaOverlayBtn(
                            icon: Icons.upload_rounded,
                            onTap: _pickCover,
                          ),
                          if (hasCover) ...[
                            const SizedBox(width: 8),
                            _mediaOverlayBtn(
                              icon: Icons.close_rounded,
                              onTap: _clearCoverMedia,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_st.serverErrors['cover_image'] != null) ...[
                  Text(
                    _st.serverErrors['cover_image']!,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12,
                      color: context.error,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _previewBadge(
                        label: hasCover ? 'تغییر تصویر' : 'انتخاب تصویر',
                        icon: hasCover
                            ? Icons.sync_rounded
                            : Icons.upload_rounded,
                        filled: true,
                        onTap: _pickCover,
                      ),
                    ),
                    if (hasCover) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: _previewBadge(
                          label: 'حذف',
                          icon: Icons.delete_outline_rounded,
                          filled: false,
                          onTap: _clearCoverMedia,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Icon(
                      Icons.movie_filter_outlined,
                      size: 18,
                      color: context.primary500,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'ویدیو معرفی',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _titleInk,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'اختیاری',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _dashedBorder(
                  radius: 18,
                  color: context.primary500.withValues(alpha: 0.35),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 148),
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: context.primary500.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.play_circle_outline_rounded,
                            size: 28,
                            color: context.primary500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          videoName ??
                              ((serverVideo != null &&
                                      serverVideo.isNotEmpty)
                                  ? 'ویدیو روی سرور ثبت شده است'
                                  : 'ویدیو را بکشید یا انتخاب کنید'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: context.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'MP4 / MOV — حداکثر ۵۰۰ مگابایت',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 11.5,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _pickFileButton(
                              hasIntroVideo ? 'تغییر فایل' : 'انتخاب فایل',
                              onTap: _pickIntroVideo,
                            ),
                            if (hasIntroVideo) ...[
                              const SizedBox(width: 8),
                              _pickFileButton(
                                'حذف',
                                onTap: _clearIntroVideoMedia,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: context.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          thumbName ??
                              ((serverThumb != null &&
                                      serverThumb.isNotEmpty)
                                  ? 'تصویر بندانگشتی ثبت‌شده'
                                  : 'بندانگشتی ویدیو (اختیاری)'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _pickFileButton(
                        hasIntroThumb ? 'تغییر' : 'انتخاب',
                        onTap: _pickIntroThumb,
                      ),
                      if (hasIntroThumb) ...[
                        const SizedBox(width: 6),
                        _pickFileButton(
                          'حذف',
                          onTap: _clearIntroThumbMedia,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _numberField(
                  label: 'مدت ویدیو معرفی (ثانیه)',
                  controller: _st.introVideoDurationCtrl,
                  hint: 'مثال: ۹۰',
                  errorText: _st.serverErrors['intro_video_duration'] ?? '',
                  onChanged: () => setState(
                    () => _st.clearServerError('intro_video_duration'),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    final n = int.tryParse(_toEnglishDigits(t));
                    if (n == null || n <= 0) return 'عدد صحیح و مثبت باشد';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaOverlayBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }

  Widget _coverFallback() {
    return Container(
      color: context.primary500.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 40,
            color: context.primary500.withValues(alpha: 0.85),
          ),
          const SizedBox(height: 8),
          Text(
            'برای افزودن کاور کلیک کنید',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ── کارت ۲: فایل‌های ضمیمه ───────────────────────────────────

  Widget _buildAttachmentsCard() {
    return _previewCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.primary500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.attach_file_rounded,
                  size: 18,
                  color: context.primary500,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'فایل‌های ضمیمه',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _titleInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_st.courseFiles.isEmpty && _st.pendingFiles.isEmpty)
            _dashedBorder(
              radius: 16,
              child: Container(
                height: 110,
                padding: const EdgeInsets.all(16),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.folder_open_outlined,
                      size: 28,
                      color: context.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'فایلی ثبت نشده — ویدیو، تصویر یا سایر فایل‌ها را اضافه کنید',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12.5,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final file in _st.courseFiles)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      _fileTypeIcon(file.fileType),
                      size: 18,
                      color: context.primary500,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        file.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: context.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      file.fileTypeLabel,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 11,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                    if (_canManage) ...[
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'ویرایش مشخصات فایل',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _editCourseFile(file),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: context.primary500,
                            ),
                          ),
                        ),
                      ),
                      Tooltip(
                        message: 'حذف فایل',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _deleteCourseFile(file),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: context.error,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          for (var i = 0; i < _st.pendingFiles.length; i++) _pendingFileRow(i),
          const SizedBox(height: 8),
          if (_st.fileUploading)
            _fileUploadProgressBlock()
          else if (_canManage)
            Row(
              children: [
                Expanded(
                  child: _previewBadge(
                    label: 'ویدیو',
                    icon: Icons.movie_outlined,
                    filled: true,
                    onTap: () => _addCourseFile(initialType: 'video'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _previewBadge(
                    label: 'تصویر',
                    icon: Icons.image_outlined,
                    filled: false,
                    onTap: () => _addCourseFile(initialType: 'image'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _previewBadge(
                    label: 'سایر فایل‌ها',
                    icon: Icons.attach_file_rounded,
                    filled: false,
                    onTap: () => _addCourseFile(initialType: 'document'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// نوار پیشرفت آپلود فایل‌های دوره — حجم ارسال‌شده / کل + درصد
  Widget _fileUploadProgressBlock() {
    final sent = _st.fileUploadSent;
    final total = _st.fileUploadTotal;
    final fraction = total > 0 ? (sent / total).clamp(0.0, 1.0) : null;
    final sentLabel = _uploadSizeLabel(sent) ?? '۰';
    final totalLabel = _uploadSizeLabel(total);
    final name = _st.fileUploadName;
    final progressText = totalLabel == null
        ? 'در حال آپلود… $sentLabel'
        : '$sentLabel از $totalLabel'
            '${fraction == null ? '' : ' (${(fraction * 100).round().toString().toPersianDigit()}٪)'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (name != null && name.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'آپلود «$name»',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.onSurface,
              ),
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: fraction,
            backgroundColor: context.surfaceContainerHighest,
            color: context.primary500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          progressText,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  /// ردیف فایل انتخاب‌شده که هنوز دوره ساخته نشده — پس از ذخیره آپلود می‌شود
  Widget _pendingFileRow(int index) {
    final (file, meta) = _st.pendingFiles[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            _fileTypeIcon(meta.fileType),
            size: 18,
            color: context.primary500,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              meta.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: file.name,
            child: Text(
              'منتظر آپلود',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.primary500,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Tooltip(
            message: 'حذف فایل از فهرست انتظار',
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _removePendingFile(index),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: context.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// آیکون نوع فایل — مطابق MEDIA_TYPE_RULES بک‌اند
  IconData _fileTypeIcon(String fileType) {
    switch (fileType) {
      case 'video':
        return Icons.movie_outlined;
      case 'audio':
        return Icons.music_note_outlined;
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'document':
        return Icons.description_outlined;
      case 'archive':
        return Icons.folder_zip_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Widget _pickFileButton(String label, {required VoidCallback onTap}) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: context.primary500.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 38,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.primary500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewBadge({
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? context.primary500 : context.primary50,
            borderRadius: BorderRadius.circular(12),
            border: filled
                ? null
                : Border.all(
                    color: context.primary200.withValues(alpha: 0.7),
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: filled ? context.onPrimary : context.primary500,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: filled ? context.onPrimary : context.primary500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── کارت ۳: پیش‌نمایش زنده کارت دوره ─────────────────────────

  Widget _buildCoursePreviewCard() {
    final priceValue = _st.isFree
        ? 'رایگان'
        : (_toEnglishDigits(_st.priceCtrl.text).isEmpty
              ? '—'
              : '${_st.priceCtrl.text.trim()} تومان');
    final durationMin = _durationValue ?? 0;
    final String durationLabel;
    if (durationMin <= 0) {
      durationLabel = '—';
    } else if (durationMin % 60 == 0) {
      durationLabel = '${_faNumLocal(durationMin ~/ 60)} ساعت';
    } else if (durationMin >= 60) {
      durationLabel =
          '${_faNumLocal((durationMin / 60).toStringAsFixed(1))} ساعت';
    } else {
      durationLabel = '${_faNumLocal(durationMin)} دقیقه';
    }

    return _previewCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Row(
              children: [
                Icon(
                  Icons.visibility_outlined,
                  size: 18,
                  color: context.primary500,
                ),
                const SizedBox(width: 8),
                Text(
                  'پیش‌نمایش زنده',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _titleInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 160,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildCoverFor(radius: 18),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 64,
                        color: Colors.black.withValues(alpha: 0.4),
                      ),
                    ),
                    PositionedDirectional(
                      bottom: 12,
                      start: 12,
                      end: 12,
                      child: Text(
                        _st.previewTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: _kFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _st.previewDesc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12.5,
                    height: 1.7,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniBadge(
                      _st.selectedCourseType != null
                          ? _labelForType(_st.selectedCourseType!)
                          : '—',
                      color: context.primary500,
                    ),
                    _miniBadge(
                      'سطح ${_st.previewLevel}',
                      color: context.success,
                    ),
                    _miniBadge(_st.previewCategory, color: context.warning),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: context.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      durationLabel,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.play_circle_outline_rounded,
                      size: 15,
                      color: context.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_st.totalLessons.toString().toPersianDigit()} جلسه',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      priceValue,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _st.isFree
                            ? context.success
                            : context.primary600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Material(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _snack('این فقط پیش‌نمایش ظاهری است'),
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        height: 46,
                        decoration: BoxDecoration(
                          color: context.primary500,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'ثبت‌نام در دوره',
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: context.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverFor({required double radius}) => _coverPreview();

  Widget _coverPreview() {
    final localCover = _st.coverImage;
    if (localCover != null) {
      return FutureBuilder<Uint8List>(
        future: localCover.readAsBytes(),
        builder: (context, snap) {
          if (!snap.hasData) return _coverFallback();
          return Image.memory(
            snap.data!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _coverFallback(),
          );
        },
      );
    }
    final resolved = MediaUrl.resolve(_st.serverCoverUrl);
    if (resolved != null) {
      return CachedNetImage(
        resolved,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _coverFallback(),
      );
    }
    return _coverFallback();
  }

  Widget _miniBadge(String label, {required Color color}) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  @override
  void dispose() {
    // آخرین وضعیت فرم را نگه دار تا اگر وسط کار نشست قطع شد، از دست نرود
    if (widget.courseId == null && !_st.hasCourseId) {
      unawaited(_persistLocalDraft());
    }
    _draftAutosave.cancel();
    _st.disposeControllers();
    _st.dispose();
    super.dispose();
  }
}

/// سوئیچ ساده بدون دایرهٔ Material (سازگار با GPU ویندوز)
class _CourseStudioToggle extends StatelessWidget {
  const _CourseStudioToggle({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? context.primary500 : context.outline,
            borderRadius: BorderRadius.circular(8),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🏷 اینپوت برچسب — Enter برای افزودن + پیشنهاد برچسب‌های قبلی
// ============================================================

class _TagInputField extends StatefulWidget {
  const _TagInputField({
    required this.controller,
    required this.suggestions,
    required this.onAdd,
  });

  final TextEditingController controller;
  final List<CourseTag> suggestions;
  final Future<void> Function(String name) onAdd;

  @override
  State<_TagInputField> createState() => _TagInputFieldState();
}

class _TagInputFieldState extends State<_TagInputField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() => setState(() {});

  List<CourseTag> get _matches {
    final q = widget.controller.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return widget.suggestions
        .where((t) => t.name.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _submit(String text) async {
    await widget.onAdd(text);
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          textInputAction: TextInputAction.done,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 15,
            color: context.onSurface,
          ),
          onSubmitted: _submit,
          decoration: InputDecoration(
            hintText: 'نام برچسب را بنویسید و Enter بزنید',
            hintStyle: TextStyle(
              fontFamily: _kFont,
              fontSize: 14,
              color: context.onSurfaceVariant,
            ),
            filled: true,
            fillColor: context.inputBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                Icons.add_rounded,
                size: 20,
                color: context.primary500,
              ),
              onPressed: () => _submit(widget.controller.text),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.outline, width: 1.4),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.primary500, width: 1.4),
            ),
          ),
        ),
        if (matches.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'پیشنهادها:',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in matches)
                ActionChip(
                  avatar: Icon(
                    Icons.sell_outlined,
                    size: 15,
                    color: context.primary500,
                  ),
                  label: Text(
                    tag.name,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => _submit(tag.name),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// ============================================================
// 🗂 پیکر دسته‌بندی — جستجوپذیر، نمایش سلسله‌مراتبی (تا ۳ سطح)
// ============================================================

/// مسیر کامل یک دسته (عنوان‌ها از ریشه تا خود) برای نمایش سلسله‌مراتب
List<String> _categoryPath(List<CourseCategory> roots, int id) {
  List<String> walk(List<CourseCategory> nodes, List<String> acc) {
    for (final n in nodes) {
      final next = [...acc, n.title];
      if (n.id == id) return next;
      final r = walk(n.children, next);
      if (r.isNotEmpty) return r;
    }
    return const [];
  }

  return walk(roots, const []);
}

/// صاف‌کردن درخت تا حداکثر ۳ سطح (عمق ۰،۱،۲)
List<({CourseCategory cat, int depth})> _flattenCategories(
  List<CourseCategory> nodes, [
  int depth = 0,
]) {
  final out = <({CourseCategory cat, int depth})>[];
  for (final n in nodes) {
    out.add((cat: n, depth: depth));
    if (depth < 2) out.addAll(_flattenCategories(n.children, depth + 1));
  }
  return out;
}

class _CategoryPickerField extends StatelessWidget {
  const _CategoryPickerField({
    required this.label,
    required this.roots,
    required this.selectedId,
    required this.onChanged,
    this.placeholder = 'انتخاب نشده',
    this.loading = false,
    this.errorText = '',
  });

  final String label;
  final List<CourseCategory> roots;
  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final String placeholder;
  final bool loading;
  final String errorText;

  @override
  Widget build(BuildContext context) {
    final path = selectedId == null
        ? const <String>[]
        : _categoryPath(roots, selectedId!);
    final display = path.isEmpty ? placeholder : path.join(' › ');
    final hasValue = path.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: context.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading
              ? null
              : () async {
                  final picked = await showDialog<int>(
                    context: context,
                    builder: (_) => _CategoryPickerDialog(
                      roots: roots,
                      selectedId: selectedId,
                    ),
                  );
                  if (picked != null) onChanged(picked);
                },
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: context.inputBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: errorText.isNotEmpty ? context.error : context.outline,
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.category_outlined,
                  size: 20,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Text(
                          display,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: hasValue
                                ? context.onSurface
                                : context.onSurfaceVariant,
                          ),
                        ),
                ),
                if (selectedId != null)
                  GestureDetector(
                    onTap: () => onChanged(null),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: context.onSurfaceVariant,
                    ),
                  )
                else
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: context.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
        if (errorText.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            errorText,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              color: context.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryPickerDialog extends StatefulWidget {
  const _CategoryPickerDialog({required this.roots, this.selectedId});

  final List<CourseCategory> roots;
  final int? selectedId;

  @override
  State<_CategoryPickerDialog> createState() => _CategoryPickerDialogState();
}

class _CategoryPickerDialogState extends State<_CategoryPickerDialog> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = _flattenCategories(widget.roots);
    final q = _search.text.trim();
    final filtered = q.isEmpty
        ? all
        : all
              .where((e) => e.cat.title.toLowerCase().contains(q.toLowerCase()))
              .toList();

    return Dialog(
      backgroundColor: context.cardBackground,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'انتخاب دسته‌بندی',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14,
                  color: context.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'جستجوی دسته‌بندی…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: context.inputBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.outline),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'دسته‌بندی‌ای یافت نشد.',
                        style: TextStyle(
                          fontFamily: _kFont,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final e = filtered[i];
                        final selected = e.cat.id == widget.selectedId;
                        return InkWell(
                          onTap: () => Navigator.pop(context, e.cat.id),
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: 16.0 + e.depth * 22,
                              end: 16,
                              top: 12,
                              bottom: 12,
                            ),
                            child: Row(
                              children: [
                                if (e.depth == 0)
                                  Icon(
                                    Icons.folder_outlined,
                                    size: 18,
                                    color: context.primary500,
                                  )
                                else
                                  Icon(
                                    Icons.description_outlined,
                                    size: 16,
                                    color: context.onSurfaceVariant,
                                  ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    e.cat.title,
                                    style: TextStyle(
                                      fontFamily: _kFont,
                                      fontSize: 14,
                                      fontWeight: e.depth == 0
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: context.onSurface,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: context.primary500,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
