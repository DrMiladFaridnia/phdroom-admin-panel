// lib/app/pages/course/course_management_desktop_view.dart
//
// «مدیریت دوره‌ها» — سوار بر Admin UI Kit (مرجع: user_list_view).
// جدول/فیلتر/KPI/پیجینیشن/حالت موبایل (کارت) همگی از admin_ui_kit
// ارث می‌برند؛ این فایل دیگر نسخهٔ مجزای موبایل ندارد (AdminTableBox
// خودش در عرض <۶۴۰px کارت موبایل می‌سازد).
// بخش‌ها: ۴ کارت KPI ← نوار فیلتر (با دکمه‌های مدیریت دسته‌بندی/انواع) ←
//         جدول دوره‌ها ← صفحه‌بندی
//
// ✅ متصل به API بک‌اند (/course/courses/) با:
//    - لیست صفحه‌بندی‌شده (۲۰ آیتم در هر صفحه از سرور)
//    - جستجو با debounce (?q=)، فیلتر وضعیت (?status=)، دسته (?category=&deep=1)
//    - حذف با تایید (DialogService) و ویرایش (هدایت به /course/create)
//    - اکشن‌های وضعیت: publish / suspend / archive / restore
//    - دیالوگ مدیریت سرفصل/فایل/مدرس/تگ (course_syllabus_manager_dialog)
//    - گیت عملیات با PermissionCacheProvider (مسیر منو: /course/courses)

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_category_management_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_management_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_geofence_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/app/admin/features/program_type/pages/program_type_selector_view.dart';

// ============================================================
// 🎨 توکن‌های محلی — هماهنگ با AdminTokens
// ============================================================

/// پالت نوع دوره — چرخه‌ای بر اساس id نوع
const List<(Color, Color)> _typePalette = [
  (AdminTokens.blue, AdminTokens.bluePale),
  (AdminTokens.purple, AdminTokens.purplePale),
  (AdminTokens.teal, AdminTokens.tealPale),
  (AdminTokens.pink, AdminTokens.pinkPale),
  (AdminTokens.orange, AdminTokens.orangePale),
  (AdminTokens.green, AdminTokens.greenPale),
];

(Color, Color) _typeColor(int? id) {
  if (id == null) return (AdminTokens.muted, AdminTokens.border);
  return _typePalette[id.abs() % _typePalette.length];
}

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(int number, {bool grouped = true}) {
  final s = number.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    buf.write(_faDigits[int.parse(s[i])]);
    final remaining = s.length - 1 - i;
    if (grouped && remaining > 0 && remaining % 3 == 0) buf.write('٬');
  }
  return buf.toString();
}

/// تاریخ شمسی + ساعت از DateTime
(String, String) _faDateTime(DateTime? dt) {
  if (dt == null) return ('—', '');
  final j = Jalali.fromDateTime(dt.toLocal());
  final date =
      '${_faNum(j.year, grouped: false)}/${_faNum(j.month).padLeft(2, '۰')}/${_faNum(j.day).padLeft(2, '۰')}';
  final time =
      '${_faNum(dt.hour).padLeft(2, '۰')}:${_faNum(dt.minute).padLeft(2, '۰')}';
  return (date, time);
}

// ============================================================
// 📚 ردیف جدول — بر پایه Course
// ============================================================

class _CourseRowData {
  const _CourseRowData({required this.course});

  final Course course;

  int get id => course.id;
  String get title => course.title;
  String get summary => course.summary ?? '';
  String get category => (course.categoryTitle ?? 'بدون دسته').trim();
  (Color, Color) get typeColor => _typeColor(course.courseTypeId);
  String get typeLabel => course.typeLabel;
  (String, String) get dateTime => _faDateTime(course.publishAt ?? course.createdAt);
  String get statusLabel => course.statusLabel;
  bool get published => course.isPublished;
  bool get isDraft => course.isDraft;
  bool get isSuspended => course.isSuspended;
  bool get isArchived => course.isArchived;
}

/// جدیدترین دوره (زمان ثبت، وگرنه تاریخ انتشار) اول.
int _newestCourseFirst(_CourseRowData a, _CourseRowData b) {
  final ad = a.course.createdAt ?? a.course.publishAt;
  final bd = b.course.createdAt ?? b.course.publishAt;
  if (ad != null && bd != null) {
    final byDate = bd.compareTo(ad);
    if (byDate != 0) return byDate;
  } else if (bd != null) {
    return 1;
  } else if (ad != null) {
    return -1;
  }
  return b.id.compareTo(a.id);
}

// ============================================================
// 🖥 صفحه اصلی (دسکتاپ + موبایل — یکپارچه در کیت)
// ============================================================

class CourseManagementDesktopView extends StatefulWidget {
  const CourseManagementDesktopView({super.key, this.initialDialog});

  /// وقتی از منوی «دسته‌بندی دوره‌ها» یا «انواع دوره» باز می‌شود،
  /// همان دیالوگ به‌صورت خودکار باز می‌گردد.
  final CourseManagementDialog? initialDialog;

  @override
  State<CourseManagementDesktopView> createState() =>
      _CourseManagementDesktopViewState();
}

class _CourseManagementDesktopViewState
    extends State<CourseManagementDesktopView> {
  final CourseService _service = CourseService();

  List<_CourseRowData> _items = const [];
  List<CourseCategory> _categories = const [];

  String _statusFilter = 'همه';
  String _categoryFilter = '0'; // '0' = همه دسته‌بندی‌ها
  String _barSearch = '';

  int _page = 1;
  int _totalCount = 0;
  int _totalPages = 1;

  // کارت‌های آماری
  int _statTotal = 0;
  int _statPublished = 0;
  int _statDraft = 0;
  int _statCategories = 0;

  bool _isLoading = true;
  Timer? _debounce;

  /// ترتیب درخواست‌های لیست — پاسخ قدیمی‌تر نادیده گرفته می‌شود
  int _reqSeq = 0;

  /// خطای لود (متفاوت از حالت «خالی»)
  String? _loadError;

  /// شناسه دوره‌ای که اکشن حذف/وضعیت رویش در جریان است
  int? _busyCourseId;

  /// برای افزودن center_id/region_id به همه درخواست‌ها (اسکوپ بک‌اند)
  CenterProvider? _center;

  final TextEditingController _barSearchCtrl = TextEditingController();

  late PermissionCacheProvider _permissionProvider;
  bool _permissionLoadRequested = false;

  // ── پرمیشن‌ها ──
  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/course/courses');
  }

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/course/courses');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/course/courses');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/course/courses');
  }

  /// دسته‌بندی/انواع/برچسب‌ها جزء همین صفحه‌اند؛ دسترسی به /course/courses کافی است
  bool get _canManageCategories {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/course/courses');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
    _center = Provider.of<CenterProvider>(context, listen: false);
    if (!_permissionProvider.isLoaded && !_permissionLoadRequested) {
      _permissionLoadRequested = true;
      // بعد از build — notifyListeners در فاز build ممنوع است
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final centerProvider = Provider.of<CenterProvider>(
          context,
          listen: false,
        );
        _permissionProvider.loadPermissions(
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    courseManagementListRevision.addListener(_onListRevision);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
    // باز کردن خودکار دیالوگ دسته‌بندی (منوی /course/categories)
    final initial = widget.initialDialog;
    if (initial == CourseManagementDialog.categories) {
      Timer(const Duration(milliseconds: 600), () {
        if (!mounted || !_canView) return;
        _openCategoryManagement();
      });
    }
  }

  @override
  void dispose() {
    courseManagementListRevision.removeListener(_onListRevision);
    _barSearchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// بعد از ثبت/ویرایش دوره: صفحهٔ اول، جدیدترین بالا.
  void _onListRevision() {
    if (!mounted) return;
    _loadStats();
    _loadCourses(page: 1);
  }

  // ── بارگذاری داده‌ها ─────────────────────────────────────────

  String? get _statusFilterValue {
    switch (_statusFilter) {
      case 'منتشر شده':
        return 'published';
      case 'پیش‌نویس':
        return 'draft';
      case 'معلق':
        return 'suspended';
      case 'بایگانی':
        return 'archived';
      default:
        return null;
    }
  }

  int? get _categoryFilterId {
    final v = int.tryParse(_categoryFilter);
    return (v == null || v <= 0) ? null : v;
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      _loadCategories(),
      _loadStats(),
    ]);
    if (mounted) await _loadCourses();
  }

  Future<void> _loadCategories() async {
    final result = await _service.getAllCategories(
      centerId: _center?.centerId,
      regionId: _center?.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _categories =
            (result['data'] as List? ?? const []).cast<CourseCategory>();
        _statCategories = _categories.length;
      });
    }
  }

  /// کارت‌های آماری از endpoint شمارش واقعی بک‌اند (یک درخواست، روی همان اسکوپ)
  Future<void> _loadStats() async {
    final result = await _service.getStatusCounts(
      centerId: _center?.centerId,
      regionId: _center?.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final data = result['data'] as Map;
      int countOf(String key) => int.tryParse((data[key] ?? 0).toString()) ?? 0;
      setState(() {
        _statTotal = countOf('total');
        _statPublished = countOf('published');
        _statDraft = countOf('draft');
      });
    }
  }

  Future<void> _loadCourses({int? page}) async {
    final seq = ++_reqSeq;
    final targetPage = page ?? _page;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    final result = await _service.getCourses(
      q: _barSearch,
      status: _statusFilterValue,
      category: _categoryFilterId,
      deep: _categoryFilterId != null,
      page: targetPage,
      ordering: '-created_at',
      centerId: _center?.centerId,
      regionId: _center?.regionId,
    );
    // پاسخ درخواست‌های قدیمی‌تر دور ریخته می‌شود (جنگ جستجوی debounce)
    if (!mounted || seq != _reqSeq) return;
    if (result['success'] == true) {
      final pg = result['data'] as CoursePaginated<Course>;
      final rows = pg.results.map((c) => _CourseRowData(course: c)).toList()
        ..sort(_newestCourseFirst);
      setState(() {
        _items = rows;
        _totalCount = pg.count;
        _totalPages = pg.totalPages < 1 ? 1 : pg.totalPages;
        _page = pg.currentPage;
        _isLoading = false;
      });
    } else {
      final error =
          result['error']?.toString() ?? 'خطا در دریافت لیست دوره‌ها';
      ToastService().showErrorGlobal(error);
      setState(() {
        if (_items.isNotEmpty) _items = const [];
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String v) {
    _barSearch = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _loadCourses(page: 1);
    });
  }

  // ── عملیات ──────────────────────────────────────────────────

  /// پیام user-facing از نتیجه سرویس؛ خطاهای فیلدی publish (400) هم نمایش داده
  /// می‌شوند و کلیدهای فنی مثل code/detail حذف می‌شوند.
  String _errorText(Map<String, dynamic> result, String fallback) {
    final errors = result['errors'];
    final msgs = <String>[];
    if (errors is Map) {
      for (final entry in errors.entries) {
        if (entry.key == 'code' || entry.key == 'detail') continue;
        final v = entry.value;
        if (v is List && v.isNotEmpty) {
          msgs.add(v.first.toString());
        } else if (v is String && v.isNotEmpty) {
          msgs.add(v);
        }
      }
    }
    final base = result['error']?.toString();
    if (msgs.isEmpty) return (base?.isNotEmpty == true) ? base! : fallback;
    final joined = msgs.join(' | ');
    if (base == null || base.isEmpty || base == joined) return joined;
    return '$base: $joined';
  }

  Future<void> _confirmDelete(_CourseRowData item) async {
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف دوره',
      message:
          'آیا از حذف دوره «${item.title}» مطمئن هستید؟ این عملیات قابل بازگشت نیست.',
      confirmText: 'حذف دوره',
    );
    if (confirmed != true || !mounted || _busyCourseId != null) return;

    setState(() => _busyCourseId = item.id);
    final result = await _service.deleteCourse(
      item.id,
      centerId: _center?.centerId,
      regionId: _center?.regionId,
    );
    if (!mounted) return;
    if (_busyCourseId == item.id) setState(() => _busyCourseId = null);

    if (result['success'] == true) {
      ToastService().showSuccessGlobal('دوره «${item.title}» حذف شد');
      await _loadStats();
      await _loadCourses();
    } else {
      ToastService().showErrorGlobal(
        _errorText(result, 'خطا در حذف دوره'),
      );
    }
  }

  /// اکشن‌های وضعیت — publish/suspend/archive/restore
  Future<void> _statusAction(_CourseRowData item, String action) async {
    if (_busyCourseId != null) return;
    String title;
    switch (action) {
      case 'publish':
        title = 'انتشار دوره';
      case 'suspend':
        title = 'تعلیق دوره';
      case 'archive':
        title = 'بایگانی دوره';
      default:
        title = 'بازگردانی دوره';
    }
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: title,
      message: 'آیا از $title «${item.title}» مطمئن هستید؟',
      confirmText: title,
    );
    if (confirmed != true || !mounted) return;
    // محافظ ارسال دوباره: تا پایان همین اکشن، ردیف busy می‌ماند
    setState(() => _busyCourseId = item.id);

    final int? cid = _center?.centerId;
    final int? rid = _center?.regionId;
    final Map<String, dynamic> result;
    switch (action) {
      case 'publish':
        result = await _service.publishCourse(item.id, centerId: cid, regionId: rid);
      case 'suspend':
        result = await _service.suspendCourse(item.id, centerId: cid, regionId: rid);
      case 'archive':
        result = await _service.archiveCourse(item.id, centerId: cid, regionId: rid);
      default:
        result = await _service.restoreCourse(item.id, centerId: cid, regionId: rid);
    }
    if (!mounted) return;
    if (_busyCourseId == item.id) setState(() => _busyCourseId = null);

    if (result['success'] == true) {
      ToastService().showSuccessGlobal('$title با موفقیت انجام شد');
      await _loadStats();
      await _loadCourses();
    } else {
      ToastService().showErrorGlobal(
        _errorText(result, 'خطا در $title'),
      );
    }
  }

  Future<void> _openCreate() async {
    // ۱) دیالوگ انتخاب نوع ثابت — شناسه API در صورت موجود بودن پاس داده می‌شود
    final picked = await showProgramTypeSelectorDialog(
      context,
      courseOnly: true,
      loadCourseTypes: () async {
        final r = await _service.getAllCourseTypes(
          centerId: _center?.centerId,
          regionId: _center?.regionId,
        );
        if (r['success'] != true) return const [];
        return [
          for (final t in (r['data'] as List).cast<CourseType>())
            ProgramTypeApiOption(
              id: t.id,
              title: t.title,
              key: (t.type.isNotEmpty ? t.type : t.code).toLowerCase(),
            ),
        ];
      },
    );
    if (picked == null || !mounted) return;
    final typeKey = picked.courseTypeKey ??
        courseTypeKeyForProgramTitle(picked.title);
    // ۲) هدایت به فرم ایجاد با شناسه/کلید نوع ثابت
    await context.push(
      '/course/create',
      extra: <String, Object?>{
        'courseTypeId': picked.courseTypeId,
        'courseTypeKey': typeKey,
      },
    );
    if (mounted) {
      await _loadStats();
      await _loadCourses(page: 1);
    }
  }

  Future<void> _openEdit(_CourseRowData item) async {
    await context.push(
      '/course/create',
      extra: {'courseId': item.id},
    );
    if (mounted) {
      await _loadStats();
      await _loadCourses(page: 1);
    }
  }

  void _openCategoryManagement() {
    showCourseCategoryManagementDialog(context).then((_) async {
      if (!mounted) return;
      // عنوان دسته در ردیف‌ها نمایش داده می‌شود → لیست هم رفرش می‌شود
      await Future.wait([_loadCategories(), _loadCourses()]);
    });
  }

  void _openGeofence(_CourseRowData item) {
    showCourseGeofenceDialog(
      context,
      courseId: item.id,
      courseTitle: item.title,
    );
  }

  void _openSyllabusManager(_CourseRowData item) {
    showCourseSyllabusManagerDialog(
      context,
      courseId: item.id,
      courseTitle: item.title,
      canManage: _canEdit,
    ).then((_) async {
      if (!mounted) return;
      await _loadCourses();
    });
  }

  // ============================================================
  // 🏗 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (!_permissionProvider.isLoaded) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (!_canView) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: 64,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AdminPage(
      loading: _isLoading,
      error: _loadError ?? '',
      onRetry: () => _loadCourses(),
      empty: !_isLoading && _loadError == null && _items.isEmpty,
      emptyTitle: 'دوره‌ای یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید یا دوره جدید بسازید',
      kpis: [
        AdminKpiData(
          label: 'دسته‌بندی‌ها',
          value: CommerceFormat.qty(_statCategories),
          icon: Icons.folder_open_rounded,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'پیش‌نویس‌ها',
          value: CommerceFormat.qty(_statDraft),
          icon: Icons.access_time_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'دوره‌های منتشر شده',
          value: CommerceFormat.qty(_statPublished),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'کل دوره‌ها',
          value: CommerceFormat.qty(_statTotal),
          icon: Icons.school_rounded,
          tone: KpiTone.blue,
        ),
      ],
      filter: _buildFilter(),
      child: _buildTable(),
    );
  }

  // ── نوار فیلتر — AdminFilterBar کیت ───────────────────────────

  Widget _buildFilter() {
    final statusItems = const [
      ('همه', 'همه'),
      ('منتشر شده', 'منتشر شده'),
      ('پیش‌نویس', 'پیش‌نویس'),
      ('معلق', 'معلق'),
      ('بایگانی', 'بایگانی'),
    ];
    final categoryOptions = [
      ('0', 'همه دسته‌بندی‌ها'),
      for (final c in _categories) ('${c.id}', c.title),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
        final status = AdminDropdown<String>(
          value: _statusFilter,
          items: statusItems,
          onChanged: (v) {
            setState(() => _statusFilter = v ?? 'همه');
            _loadCourses(page: 1);
          },
          width: 130,
        );
        final category = AdminDropdown<String>(
          value: _categoryFilter,
          items: categoryOptions,
          onChanged: (v) {
            setState(() => _categoryFilter = v ?? '0');
            _loadCourses(page: 1);
          },
          width: 180,
        );
        final search = AdminSearchField(
          controller: _barSearchCtrl,
          hint: 'جستجو در عنوان یا توضیحات دوره...',
          onChanged: _onSearchChanged,
          width: narrow ? 260 : null,
        );
        final categoriesButton = AdminButton(
          label: 'دسته‌بندی‌ها',
          icon: Icons.folder_open_rounded,
          kind: AdminButtonKind.ghost,
          mobileFab: true,
          onPressed:
              _canManageCategories ? _openCategoryManagement : null,
        );
        final addButton = AdminButton(
          label: 'افزودن دوره جدید',
          icon: Icons.add_rounded,
          onPressed: _canAdd ? _openCreate : null,
        );
        return AdminFilterBar(
          narrow: narrow,
          children: narrow
              ? [
                  status,
                  category,
                  search,
                  if (_canManageCategories) categoriesButton,
                  if (_canAdd) addButton,
                ]
              : [
                  status,
                  category,
                  Expanded(child: search),
                  if (_canManageCategories) categoriesButton,
                  if (_canAdd) addButton,
                ],
        );
      },
    );
  }

  // ── جدول دوره‌ها — AdminTableBox کیت ────────────────────────────

  Widget _buildTable() {
    final shownCount = _items.length;
    final from = _totalCount == 0 ? 0 : (_page - 1) * 20 + 1;
    final to = (_page - 1) * 20 + shownCount;

    return AdminTableBox(
      minRowWidth: 1180,
      page: _page,
      pages: _totalPages,
      onPage: (p) => _loadCourses(page: p),
      rangeText:
          'نمایش ${_faNum(from)} تا ${_faNum(to)} از ${_faNum(_totalCount)} دوره',
      columns: const [
        AdminColumn('تصویر', flex: 2),
        AdminColumn('عنوان دوره', flex: 6),
        AdminColumn('نوع', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('قیمت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('دسته', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('تاریخ انتشار', flex: 3, alignment: AlignmentDirectional.center),
        AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final item in _items) _buildCourseRow(item),
      ],
    );
  }

  AdminRowData _buildCourseRow(_CourseRowData item) {
    // ماشین وضعیت واقعی بک‌اند:
    //   draft      → publish / archive
    //   published  → suspend / archive
    //   suspended  → publish / archive
    //   archived   → restore
    final bool busy = _busyCourseId == item.id;
    final (typeFg, typeBg) = item.typeColor;
    final (date, time) = item.dateTime;

    final statusActions = <AdminRowAction>[
      if (!busy && (item.isDraft || item.isSuspended))
        AdminRowAction(
          label: 'انتشار',
          icon: Icons.publish_rounded,
          onTap: () => _statusAction(item, 'publish'),
        ),
      if (!busy && item.published)
        AdminRowAction(
          label: 'تعلیق',
          icon: Icons.pause_circle_outline_rounded,
          onTap: () => _statusAction(item, 'suspend'),
        ),
      if (!busy &&
          (item.isDraft || item.published || item.isSuspended))
        AdminRowAction(
          label: 'بایگانی',
          icon: Icons.archive_outlined,
          onTap: () => _statusAction(item, 'archive'),
        ),
      if (!busy && item.isArchived)
        AdminRowAction(
          label: 'بازگردانی به پیش‌نویس',
          icon: Icons.restore_rounded,
          onTap: () => _statusAction(item, 'restore'),
        ),
    ];

    final actions = busy
        ? const SizedBox(
            width: 34,
            height: 34,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AdminTokens.blue,
              ),
            ),
          )
        : Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              if (_canEdit)
                AdminRowActionIcon(
                  icon: Icons.edit_rounded,
                  tooltip: 'ویرایش',
                  onTap: () => _openEdit(item),
                ),
              AdminRowActionIcon(
                icon: Icons.playlist_add_rounded,
                tooltip: 'مدیریت سرفصل، فایل، مدرس و برچسب',
                onTap: () => _openSyllabusManager(item),
              ),
              if (_canEdit)
                AdminRowActionIcon(
                  icon: Icons.event_available_outlined,
                  tooltip: 'برنامه کلاس‌ها و جلسات این دوره',
                  onTap: () => context.push('/calendar-scheduling/academics?course_id=${item.id}'),
                ),
              AdminRowActionIcon(
                icon: Icons.location_on_outlined,
                tooltip: 'محدوده حضور (geofence)',
                onTap: () => _openGeofence(item),
              ),
              if (statusActions.isNotEmpty)
                AdminRowActions(actions: statusActions),
              if (_canDelete)
                AdminRowActionIcon(
                  icon: Icons.delete_rounded,
                  tooltip: 'حذف',
                  isDelete: true,
                  onTap: () => _confirmDelete(item),
                ),
            ],
          );

    return AdminRowData(
      onTap: _canEdit ? () => _openEdit(item) : null,
      mobile: [
        AdminMobileField('عنوان دوره', item.title),
        AdminMobileField(
          'وضعیت',
          _Badge(
            text: item.statusLabel,
            bg: item.published
                ? AdminTokens.greenPale
                : (item.isSuspended ? AdminTokens.orangePale : AdminTokens.bluePale),
            fg: item.published
                ? AdminTokens.green
                : (item.isSuspended ? AdminTokens.orange : AdminTokens.blue),
          ),
        ),
        AdminMobileField(
          'نوع',
          _Badge(text: item.typeLabel, bg: typeBg, fg: typeFg),
        ),
        AdminMobileField(
          'قیمت',
          Text(
            item.course.priceLabel,
            style: adminCellStyle(
              bold: true,
              color: item.course.isFree ? AdminTokens.green : null,
            ),
          ),
        ),
        AdminMobileField('دسته', item.category),
        AdminMobileField(
          'تاریخ انتشار',
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(date, style: adminCellStyle()),
              if (time.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(time, style: adminSoftCellStyle()),
              ],
            ],
          ),
        ),
        AdminMobileField('عملیات', actions),
      ],
      cells: [
        _CourseThumbnail(imageUrl: item.course.coverImage),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminCellStyle(bold: true),
            ),
            if (item.summary.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                item.summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminSoftCellStyle(),
              ),
            ],
          ],
        ),
        _Badge(text: item.typeLabel, bg: typeBg, fg: typeFg),
        Text(
          item.course.priceLabel,
          style: adminCellStyle(
            bold: true,
            color: item.course.isFree ? AdminTokens.green : null,
          ),
        ),
        Text(
          item.category,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: adminSoftCellStyle(),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(date, style: adminCellStyle()),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(time, style: adminSoftCellStyle()),
            ],
          ],
        ),
        _Badge(
          text: item.statusLabel,
          bg: item.published
              ? AdminTokens.greenPale
              : (item.isSuspended ? AdminTokens.orangePale : AdminTokens.bluePale),
          fg: item.published
              ? AdminTokens.green
              : (item.isSuspended ? AdminTokens.orange : AdminTokens.blue),
        ),
        actions,
      ],
    );
  }
}

// ============================================================
// 🧩 اجزای مشترک
// ============================================================

class _CourseThumbnail extends StatelessWidget {
  const _CourseThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = MediaUrl.resolve(imageUrl);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 112,
        height: 65,
        color: AdminTokens.bluePale,
        child: url == null
            ? Icon(Icons.school_rounded, size: 22, color: AdminTokens.muted)
            : CachedNetImage(
                url,
                width: 112,
                height: 65,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.school_rounded,
                  size: 22,
                  color: AdminTokens.muted,
                ),
              ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AdminText.ts(AdminText.caption, FontWeight.w600, fg),
      ),
    );
  }
}
