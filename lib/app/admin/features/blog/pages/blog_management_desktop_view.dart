// lib/app/pages/blog/blog_management_desktop_view.dart
//
// «مدیریت اخبار» — سوار بر Admin UI Kit (مرجع: user_list_view).
// جدول/فیلتر/KPI/پیجینیشن/حالت موبایل (کارت) همگی از admin_ui_kit
// ارث می‌برند؛ این فایل دیگر نسخهٔ مجزای موبایل ندارد (AdminTableBox
// خودش در عرض <۶۴۰px کارت موبایل می‌سازد).
// بخش‌ها: ۴ کارت KPI ← نوار فیلتر (با دکمه مدیریت دسته‌بندی‌ها)
//         ← جدول اخبار ← صفحه‌بندی
// محتوای ثابت مسیر جدا دارد (/blog/static-content) و تب این صفحه نیست.
//
// ✅ متصل به API بک‌اند (/api/blog/posts/) با:
//    - لیست صفحه‌بندی‌شده (۲۰ آیتم در هر صفحه از سرور)
//    - جستجو با debounce (?q=)، فیلتر وضعیت (?active=) و دسته (?category=&deep=1)
//    - حذف با تایید (DialogService) و ویرایش (هدایت به /blog/create)
//    - گیت کردن عملیات با PermissionCacheProvider (/blog/management)

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_sections.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_content_dialog.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_sections_panel.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_category_management_dialog.dart';

// ============================================================
// 🎨 توکن‌های محلی — هماهنگ با AdminTokens
// ============================================================

/// پالت رنگ دسته‌بندی‌ها — چرخه‌ای بر اساس id دسته
const List<(Color, Color)> _categoryPalette = [
  (AdminTokens.blue, AdminTokens.bluePale),
  (AdminTokens.purple, AdminTokens.purplePale),
  (AdminTokens.teal, AdminTokens.tealPale),
  (AdminTokens.pink, AdminTokens.pinkPale),
  (AdminTokens.orange, AdminTokens.orangePale),
  (AdminTokens.green, AdminTokens.greenPale),
];

(Color, Color) _categoryColor(int? id) {
  if (id == null) return (AdminTokens.muted, AdminTokens.border);
  return _categoryPalette[id.abs() % _categoryPalette.length];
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

/// تاریخ شمسی + ساعت از DateTime (همیشه به وقت محلی — نه UTC خام)
(String, String) _faDateTime(DateTime? dt) {
  if (dt == null) return ('—', '');
  final local = dt.toLocal();
  final j = Jalali.fromDateTime(local);
  final date =
      '${_faNum(j.year, grouped: false)}/${_faNum(j.month).padLeft(2, '۰')}/${_faNum(j.day).padLeft(2, '۰')}';
  final time =
      '${_faNum(local.hour).padLeft(2, '۰')}:${_faNum(local.minute).padLeft(2, '۰')}';
  return (date, time);
}

// ============================================================
// 📰 ردیف جدول — بر پایه BlogPost
// ============================================================

class _NewsRowData {
  const _NewsRowData({required this.post});

  final BlogPost post;

  int get id => post.id;
  String get title => BlogHtmlDocument.plainText(post.title);
  String get summary => BlogHtmlDocument.plainText(post.summary);
  String get category => (post.categoryTitle ?? 'بدون دسته').trim();
  (Color, Color) get categoryColor => _categoryColor(post.category);
  (String, String) get dateTime => _faDateTime(post.publishAt ?? post.createdAt);
  bool get published => post.isActive;

  /// پست محتوای ثابت «کلید رجیستری» دارد و نباید از فرم خبر باز شود
  /// (قانون #۵۴/#۷).
  bool get isStatic => (post.key ?? '').trim().isNotEmpty;
}

// ============================================================
// 🖥 صفحه اصلی (دسکتاپ + موبایل — یکپارچه در کیت)
// ============================================================

class BlogManagementDesktopView extends StatefulWidget {
  const BlogManagementDesktopView({super.key});

  @override
  State<BlogManagementDesktopView> createState() =>
      _BlogManagementDesktopViewState();
}

class _BlogManagementDesktopViewState extends State<BlogManagementDesktopView> {
  final BlogService _service = BlogService();

  List<_NewsRowData> _items = const [];
  List<BlogCategory> _categories = const [];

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
  bool _isDeleting = false;
  Timer? _debounce;

  final TextEditingController _barSearchCtrl = TextEditingController();

  late PermissionCacheProvider _permissionProvider;

  // ── پرمیشن‌ها ──
  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/blog/management');
  }

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/blog/management');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/blog/management');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/blog/management');
  }

  bool get _canManageCategories {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/blog/management');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
    if (!_permissionProvider.isLoaded) {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      _permissionProvider.loadPermissions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    blogManagementListRevision.addListener(_onListRevision);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  @override
  void dispose() {
    blogManagementListRevision.removeListener(_onListRevision);
    _barSearchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// بعد از ثبت/ویرایش خبر: صفحهٔ اول، جدیدترین بالا.
  void _onListRevision() {
    if (!mounted) return;
    _loadStats();
    _loadPosts(page: 1);
  }

  // ── بارگذاری داده‌ها ─────────────────────────────────────────

  bool? get _activeFilter {
    switch (_statusFilter) {
      case 'منتشر شده':
        return true;
      case 'پیش‌نویس':
        return false;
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
    if (mounted) await _loadPosts();
  }

  Future<void> _loadCategories() async {
    final result = await _service.getAllCategories();
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _categories =
            (result['data'] as List? ?? const []).cast<BlogCategory>();
        _statCategories = _categories.length;
      });
    }
  }

  Future<void> _loadStats() async {
    // کارت‌های آماری مربوط به تب «اخبار» است؛ پست‌های محتوای ثابت نباید در
    // آن‌ها شمرده شوند (قانون #۵۴/#۸).
    final results = await Future.wait([
      _service.getPosts(page: 1, content: 'news'),
      _service.getPosts(page: 1, active: true, content: 'news'),
      _service.getPosts(page: 1, active: false, content: 'news'),
    ]);
    if (!mounted) return;
    int countOf(int i) {
      final r = results[i];
      if (r['success'] == true) {
        return (r['data'] as BlogPaginated<BlogPost>).count;
      }
      return 0;
    }
    setState(() {
      _statTotal = countOf(0);
      _statPublished = countOf(1);
      _statDraft = countOf(2);
    });
  }

  Future<void> _loadPosts({int? page}) async {
    setState(() => _isLoading = true);
    final result = await _service.getPosts(
      q: _barSearch,
      active: _activeFilter,
      category: _categoryFilterId,
      deep: _categoryFilterId != null,
      page: page ?? _page,
      // محتوای ثابت مسیر جدا دارد و حتی زیر دستهٔ خبری اینجا دیده نمی‌شود.
      content: 'news',
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final pg = result['data'] as BlogPaginated<BlogPost>;
      setState(() {
        _items = pg.results.map((p) => _NewsRowData(post: p)).toList();
        _totalCount = pg.count;
        _totalPages = pg.totalPages < 1 ? 1 : pg.totalPages;
        _page = pg.currentPage;
        _isLoading = false;
      });
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت لیست اخبار',
      );
      setState(() {
        _items = const [];
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String v) {
    _barSearch = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _loadPosts(page: 1);
    });
  }

  // ── عملیات ──────────────────────────────────────────────────

  void _snack(String message) => ToastService().showSuccessGlobal(message);

  Future<void> _confirmDelete(_NewsRowData item) async {
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف خبر',
      message:
          'آیا از حذف خبر «${item.title}» مطمئن هستید؟ این عملیات قابل بازگشت نیست.',
      confirmText: 'حذف خبر',
    );
    if (confirmed != true || !mounted || _isDeleting) return;

    setState(() => _isDeleting = true);
    final result = await _service.deletePost(item.id);
    if (!mounted) return;
    setState(() => _isDeleting = false);

    if (result['success'] == true) {
      ToastService().showSuccessGlobal('خبر «${item.title}» حذف شد');
      await _loadStats();
      await _loadPosts();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف خبر',
      );
    }
  }

  // ── تکثیر و انتشار سریع (منوی «بیشتر») ───────────────────────

  Future<void> _duplicatePost(_NewsRowData item) async {
    final result = await _service.duplicatePost(item.id);
    if (!mounted) return;
    if (result['success'] == true) {
      _snack('نسخه کپی «${item.title}» به‌عنوان پیش‌نویس ساخته شد');
      await _loadStats();
      await _loadPosts();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در تکثیر',
      );
    }
  }

  Future<void> _togglePublish(_NewsRowData item) async {
    final result = await _service.updatePost(
      id: item.id,
      isActive: !item.published,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      _snack(item.published ? 'منتشر شد' : 'از انتشار خارج شد');
      await _loadStats();
      await _loadPosts();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در تغییر وضعیت انتشار',
      );
    }
  }

  List<AdminRowAction> _rowMenuActions(_NewsRowData item) => [
        if (_canAdd)
          AdminRowAction(
            label: 'تکثیر (پیش‌نویس)',
            icon: Icons.copy_all_rounded,
            onTap: () => _duplicatePost(item),
          ),
        if (_canEdit)
          AdminRowAction(
            label: item.published ? 'از انتشار خارج کردن' : 'انتشار',
            icon: item.published
                ? Icons.unpublished_outlined
                : Icons.publish_rounded,
            onTap: () => _togglePublish(item),
          ),
      ];

  Future<void> _openCreate() async {
    await context.push('/blog/create');
    if (mounted) {
      await _loadStats();
      await _loadPosts();
    }
  }

  Future<void> _openEdit(_NewsRowData item) async {
    // پست محتوای ثابت از فرم خبر باز نمی‌شود؛ دیالوگ همان بخش (قانون #۵۴/#۷)
    if (item.isStatic) {
      await _openStaticEdit(item);
      return;
    }
    await context.push('/blog/create', extra: {'postId': item.id});
    if (mounted) {
      await _loadStats();
      await _loadPosts();
    }
  }

  int get _scopeCenterId {
    try {
      return Provider.of<CenterProvider>(context, listen: false).centerId;
    } catch (_) {
      return -1;
    }
  }

  int get _scopeRegionId {
    try {
      return Provider.of<CenterProvider>(context, listen: false).regionId;
    } catch (_) {
      return -1;
    }
  }

  /// ویرایش پست محتوای ثابت از دیالوگ مخصوص همان بخش رجیستری.
  Future<void> _openStaticEdit(_NewsRowData item) async {
    final found = await lookupStaticSection(
      _service,
      key: item.post.key ?? '',
      centerId: _scopeCenterId,
      regionId: _scopeRegionId,
    );
    if (!mounted) return;
    final StaticSection? section = found.section;
    if (!found.success || section == null) {
      ToastService().showErrorGlobal(
        found.error ?? 'خطا در دریافت بخش‌های محتوای ثابت',
      );
      return;
    }
    final changed = await showStaticContentDialog(
      context,
      section,
      centerId: _scopeCenterId,
      regionId: _scopeRegionId,
    );
    if (changed == true && mounted) {
      await _loadStats();
      await _loadPosts();
    }
  }

  void _openCategoryManagement() {
    showBlogCategoryManagementDialog(context).then((_) async {
      if (!mounted) return;
      await _loadCategories();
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
      empty: !_isLoading && _items.isEmpty,
      emptyTitle: 'خبری یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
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
          label: 'اخبار منتشر شده',
          value: CommerceFormat.qty(_statPublished),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'کل اخبار',
          value: CommerceFormat.qty(_statTotal),
          icon: Icons.send_rounded,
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
            _loadPosts(page: 1);
          },
          width: 130,
        );
        final category = AdminDropdown<String>(
          value: _categoryFilter,
          items: categoryOptions,
          onChanged: (v) {
            setState(() => _categoryFilter = v ?? '0');
            _loadPosts(page: 1);
          },
          width: 180,
        );
        final search = AdminSearchField(
          controller: _barSearchCtrl,
          hint: 'جستجو در عنوان یا متن خبر...',
          onChanged: _onSearchChanged,
          width: narrow ? 260 : null,
        );
        final categoriesButton = AdminButton(
          label: 'مدیریت دسته‌بندی‌ها',
          icon: Icons.folder_open_rounded,
          kind: AdminButtonKind.ghost,
          mobileFab: true,
          onPressed: _canManageCategories ? _openCategoryManagement : null,
        );
        final addButton = AdminButton(
          label: 'افزودن خبر جدید',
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

  // ── جدول اخبار — AdminTableBox کیت ────────────────────────────

  Widget _buildTable() {
    final shownCount = _items.length;
    final from = _totalCount == 0 ? 0 : (_page - 1) * 20 + 1;
    final to = (_page - 1) * 20 + shownCount;

    return AdminTableBox(
      minRowWidth: 1080,
      page: _page,
      pages: _totalPages,
      onPage: (p) => _loadPosts(page: p),
      rangeText:
          'نمایش ${_faNum(from)} تا ${_faNum(to)} از ${_faNum(_totalCount)} خبر',
      columns: const [
        AdminColumn('تصویر', flex: 2),
        AdminColumn('عنوان خبر', flex: 6),
        AdminColumn('دسته‌بندی', flex: 4, alignment: AlignmentDirectional.center),
        AdminColumn('تاریخ انتشار', flex: 3, alignment: AlignmentDirectional.center),
        AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final item in _items) _buildNewsRow(item),
      ],
    );
  }

  AdminRowData _buildNewsRow(_NewsRowData item) {
    final (categoryFg, categoryBg) = item.categoryColor;
    final (date, time) = item.dateTime;
    final menu = _rowMenuActions(item);

    return AdminRowData(
      onTap: _canEdit ? () => _openEdit(item) : null,
      mobile: [
        AdminMobileField('عنوان خبر', item.title),
        AdminMobileField(
          'وضعیت',
          _Badge(
            text: item.published ? 'منتشر شده' : 'پیش‌نویس',
            bg: item.published ? AdminTokens.greenPale : AdminTokens.bluePale,
            fg: item.published ? AdminTokens.green : AdminTokens.blue,
          ),
        ),
        AdminMobileField(
          'دسته‌بندی',
          _Badge(text: item.category, bg: categoryBg, fg: categoryFg),
        ),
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
        AdminMobileField(
          'عملیات',
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (menu.isNotEmpty) AdminRowActions(actions: menu),
              if (_canEdit)
                AdminRowActionIcon(
                  icon: Icons.edit_rounded,
                  tooltip: 'ویرایش',
                  onTap: () => _openEdit(item),
                ),
              if (_canDelete)
                AdminRowActionIcon(
                  icon: Icons.delete_rounded,
                  tooltip: 'حذف',
                  isDelete: true,
                  onTap: () => _confirmDelete(item),
                ),
            ],
          ),
        ),
      ],
      cells: [
        _PostThumbnail(imageUrl: item.post.coverImage),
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
        _Badge(text: item.category, bg: categoryBg, fg: categoryFg),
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
          text: item.published ? 'منتشر شده' : 'پیش‌نویس',
          bg: item.published ? AdminTokens.greenPale : AdminTokens.bluePale,
          fg: item.published ? AdminTokens.green : AdminTokens.blue,
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (menu.isNotEmpty) AdminRowActions(actions: menu),
            if (_canEdit) ...[
              AdminRowActionIcon(
                icon: Icons.edit_rounded,
                tooltip: 'ویرایش',
                onTap: () => _openEdit(item),
              ),
              const SizedBox(width: 5),
            ],
            if (_canDelete)
              AdminRowActionIcon(
                icon: Icons.delete_rounded,
                tooltip: 'حذف',
                isDelete: true,
                onTap: () => _confirmDelete(item),
              ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// 🧩 اجزای مشترک
// ============================================================

class _PostThumbnail extends StatelessWidget {
  const _PostThumbnail({required this.imageUrl});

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
            ? Icon(Icons.image_outlined, size: 22, color: AdminTokens.muted)
            : CachedNetImage(
                url,
                width: 112,
                height: 65,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.image_outlined,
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
        maxLines: 2,
        softWrap: true,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AdminText.ts(AdminText.caption, FontWeight.w600, fg),
      ),
    );
  }
}
