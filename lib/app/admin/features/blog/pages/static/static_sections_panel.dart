// lib/app/pages/blog/static/static_sections_panel.dart
//
// 🧱 پنل مدیریت محتوای ثابت مبتنی بر «صفحه» (قانون #۱۸/#۱۹/#۵۰/#۵۱)
//
// این پنل هیچ سبک دست‌سازی ندارد؛ همان‌طور که صفحهٔ «تخفیف‌ها» از
// Admin UI Kit ارث می‌برد (قانون کیت: هیچ صفحهٔ ادمینی جدول/فیلتر/خالی
// دست‌ساز نمی‌سازد)، این‌جا هم فیلترها AdminFilterBar، جدول AdminTableBox
// و عملیات ردیف AdminRowActionIcon است. تنها جزء محلی، ردیف چیپ «صفحه‌ها»
// است که معادلی در کیت ندارد و رنگ‌هایش هم از AdminTokens خوانده می‌شود.
//
// داده‌ها از GET /api/blog/posts/static-sections/ (یک request) می‌آیند.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_sections.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_content_dialog.dart';

/// پالت رنگ بج صفحه‌ها — چرخه‌ای بر اساس ترتیب صفحه در رجیستری.
/// جفت‌ها مستقیماً از تون‌های KPI کیت خوانده می‌شوند (سبک تخفیف‌ها).
const List<KpiTone> _pageTones = [
  KpiTone.blue,
  KpiTone.purple,
  KpiTone.teal,
  KpiTone.pink,
  KpiTone.orange,
  KpiTone.green,
];

KpiTone _pageTone(int index) => _pageTones[index % _pageTones.length];

/// عنوان صفحه بدون پیشوند کانال («سایت — …»).
String _pageLabel(String title) {
  var t = title.trim();
  for (final prefix in const ['سایت — ', 'سایت - ', 'سایت _ ', 'سایت_']) {
    if (t.startsWith(prefix)) {
      t = t.substring(prefix.length).trim();
      break;
    }
  }
  return t.isEmpty ? title : t;
}

/// نتیجه یافتن بخش محتوای ثابت از روی کلید رجیستری.
typedef StaticSectionLookup = ({bool success, StaticSection? section, String? error});

/// یافتن بخش از روی `key` با همان درخواست رجیستری (برای باز کردن دیالوگ
/// به‌جای فرم خبر — قانون #۵۴/#۷).
Future<StaticSectionLookup> lookupStaticSection(
  BlogService service, {
  required String key,
  int centerId = -1,
  int regionId = -1,
}) async {
  final trimmed = key.trim();
  if (trimmed.isEmpty) {
    return (success: false, section: null, error: 'کلید این محتوا نامشخص است.');
  }
  final result = await service.getStaticSections(
    centerId: centerId,
    regionId: regionId,
    key: trimmed,
  );
  if (result['success'] != true) {
    return (
      success: false,
      section: null,
      error: result['error']?.toString() ??
          'خطا در دریافت بخش‌های محتوای ثابت',
    );
  }
  for (final page
      in (result['data'] as List? ?? const []).cast<StaticPage>()) {
    for (final section in page.sections) {
      if (section.key == trimmed) {
        return (success: true, section: section, error: null);
      }
    }
  }
  return (
    success: false,
    section: null,
    error: 'این بخش در فهرست محتوای ثابت پیدا نشد.',
  );
}

/// یک ردیف جدول: بخش + صفحهٔ والدش.
class _SectionRow {
  const _SectionRow({
    required this.page,
    required this.pageIndex,
    required this.section,
  });

  final StaticPage page;
  final int pageIndex;
  final StaticSection section;
}

class StaticSectionsPanel extends StatefulWidget {
  const StaticSectionsPanel({
    super.key,
    required this.canEdit,
    this.onContentChanged,
    this.service,
  });

  final bool canEdit;
  final VoidCallback? onContentChanged;
  final BlogService? service;

  @override
  State<StaticSectionsPanel> createState() => StaticSectionsPanelState();
}

class StaticSectionsPanelState extends State<StaticSectionsPanel> {
  late final BlogService _service = widget.service ?? BlogService();

  /// صفحهٔ فعلی با بخش‌ها + خلاصهٔ post (از API با page_id).
  List<StaticPage> _pages = const [];

  /// فهرست همهٔ صفحه‌ها برای چیپ‌ها (معمولاً بدون sections).
  List<StaticPage> _pageIndex = const [];

  /// برچسب نوعِ اعلام‌شده بک‌اند به ازای کلید بخش (قانون #۶۲).
  Map<String, String> _typeLabels = const {};

  /// دامنه‌ای که بک‌اند رجیستری را برایش resolve کرده (همراه پاسخ می‌آید؛
  /// در پاسخ‌های قدیمی/فاقد آن همان سراسری در نظر گرفته می‌شود).
  StaticScopeInfo _scope = const StaticScopeInfo();

  /// کلید بخشی که «ساخت نسخه» رویش در حال اجراست (جلوگیری از دابل‌تپ).
  String? _copyBusyKey;
  bool _isLoading = true;

  // ── فیلترها — همان حالات تب اخبار (کیت ادمین) ──
  String _statusFilter = 'همه'; // همه | منتشر شده | پیش‌نویس
  String _search = '';
  final TextEditingController _searchCtrl = TextEditingController();

  /// صفحهٔ انتخاب‌شده در ردیف چیپ‌ها؛ 'all' = همهٔ بخش‌ها یک‌جا (سنگین — فقط اپ).
  /// پیش‌فرض «هدر صفحات» تا مدیر سریع عنوان/متن/تصویر هدرها را ببیند.
  String _selectedPageId = 'web_page_headers';

  /// کانال: اپ (خانهٔ موبایل) یا سایت HTML.
  String _channelFilter = 'site';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _centerId {
    try {
      return Provider.of<CenterProvider>(context, listen: false).centerId;
    } catch (_) {
      return -1;
    }
  }

  int get _regionId {
    try {
      return Provider.of<CenterProvider>(context, listen: false).regionId;
    } catch (_) {
      return -1;
    }
  }

  Future<void> load() async {
    setState(() => _isLoading = true);
    final pageId = _selectedPageId == 'all' ? null : _selectedPageId;
    final result = await _service.getStaticSections(
      centerId: _centerId,
      regionId: _regionId,
      pageId: pageId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final pages = (result['data'] as List? ?? const []).cast<StaticPage>();
      final index = (result['page_index'] as List? ?? const []).cast<StaticPage>();
      final rawLabels = result['type_labels'];
      setState(() {
        _pages = pages;
        // اگر سرور قدیمی page_index نداد، از خود pages برای چیپ استفاده کن
        _pageIndex = index.isNotEmpty ? index : pages;
        if (rawLabels is Map) {
          final merged = Map<String, String>.from(_typeLabels);
          rawLabels.forEach((k, v) {
            merged[k.toString()] = v.toString();
          });
          _typeLabels = merged;
        }
        _scope = result['scope'] is StaticScopeInfo
            ? result['scope'] as StaticScopeInfo
            : const StaticScopeInfo();
        _isLoading = false;
      });
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت بخش‌های محتوای ثابت',
      );
      setState(() {
        _pages = const [];
        _typeLabels = const {};
        _scope = const StaticScopeInfo();
        _isLoading = false;
      });
    }
  }

  bool _pageMatchesChannel(StaticPage page) {
    final isWeb = page.id.startsWith('web_');
    if (_channelFilter == 'site') return isWeb;
    if (_channelFilter == 'app') return page.id == 'home';
    return true;
  }

  List<StaticPage> get _visiblePages =>
      _pageIndex.where(_pageMatchesChannel).toList(growable: false);

  String _defaultPageForChannel(String channel) {
    if (channel == 'app') return 'home';
    final web = _pageIndex.where((p) => p.id.startsWith('web_')).toList();
    final filled = web
        .where((p) => p.sectionCount > 0 || p.sections.isNotEmpty)
        .toList();
    for (final id in const ['web_page_headers', 'web_home', 'web_about']) {
      if (filled.any((p) => p.id == id)) return id;
    }
    if (filled.isNotEmpty) return filled.first.id;
    if (web.isNotEmpty) return web.first.id;
    return 'web_page_headers';
  }

  Future<void> _selectChannel(String channel) async {
    final nextPage = _defaultPageForChannel(channel);
    setState(() {
      _channelFilter = channel;
      _selectedPageId = nextPage;
    });
    await load();
  }

  Future<void> _selectPage(String pageId) async {
    if (pageId == 'all' && _channelFilter == 'site') {
      // جلوگیری از درخواست/رندر هزاران بخش سایت
      ToastService().showErrorGlobal(
        'برای سایت HTML یک صفحه را انتخاب کنید؛ نمایش همه سنگین است.',
      );
      return;
    }
    setState(() => _selectedPageId = pageId);
    await load();
  }

  /// فقط بخش‌های محتوایی قابل‌ویرایش (نه خرده‌متن‌های قالب / تیتر خالی).
  /// هدر صفحات (`*_intro` از نوع HERO) عمداً قابل‌ویرایش‌اند.
  bool _isEditableContentSection(StaticSection section) {
    final key = section.key.trim();
    final title = section.title.trim();
    if (key.isEmpty || title.isEmpty) return false;
    // هدر صفحات و سایر هیروها با کلید *_intro نباید فیلتر شوند
    if (section.type == ContentPresentationType.hero) return true;
    if (key.endsWith('_head') || key.endsWith('_intro')) return false;
    // خرده‌متن‌های قالب HTML اتصال‌یافته
    if (RegExp(r'_[xyzr]\d+$').hasMatch(key)) return false;
    if (key == 'web_home_gallery_categories') return false; // از داخل نگارخانه مدیریت می‌شود
    return true;
  }

  int _sectionSortRank(String key) {
    const order = [
      'web_matching_intro',
      'web_tests_intro',
      'web_courses_intro',
      'web_magazine_intro',
      'web_news_intro',
      'web_subscriptions_intro',
      'web_consultants_intro',
      'web_about_intro',
      'web_contact_intro',
      'web_search_intro',
      'web_home_hero_slides',
      'web_home_hero_actions',
      'web_home_services',
      'web_home_features',
      'web_home_consultants',
      'web_home_partners',
      'web_home_promo',
      'web_home_gallery',
      'web_home_benefits',
      'web_matching_steps',
    ];
    final i = order.indexOf(key);
    return i < 0 ? 1000 + key.hashCode.abs() % 100 : i;
  }

  /// ردیف‌های فیلترشده — جستجو در عنوان/کلید/توضیح بخش و عنوان صفحه.
  List<_SectionRow> get _rows {
    final q = _search.trim();
    final list = <_SectionRow>[];
    final indexById = {for (final p in _pageIndex) p.id: p};
    for (var i = 0; i < _pages.length; i++) {
      final page = _pages[i];
      if (!_pageMatchesChannel(indexById[page.id] ?? page)) continue;
      if (_selectedPageId != 'all' && _selectedPageId != page.id) {
        continue;
      }
      final pageIndex = _pageIndex.indexWhere((p) => p.id == page.id);
      var sections = page.sections.where(_isEditableContentSection).toList();
      // اپ بعد از ورود فقط اسلایدر سه‌تایی صفحهٔ اصلی را نشان می‌دهد.
      if (_channelFilter == 'app') {
        sections = sections.where((s) => s.key == 'home_top_images').toList();
      }
      sections.sort(
        (a, b) => _sectionSortRank(a.key).compareTo(_sectionSortRank(b.key)),
      );
      for (final section in sections) {
        if (_statusFilter == 'منتشر شده' &&
            !(section.post != null && section.post!.isActive)) {
          continue;
        }
        if (_statusFilter == 'پیش‌نویس' &&
            !(section.post != null && !section.post!.isActive)) {
          continue;
        }
        if (q.isNotEmpty) {
          final haystack =
              '${section.title} ${section.description} ${_pageLabel(page.title)} ${section.key}';
          if (!haystack.contains(q)) continue;
        }
        list.add(
          _SectionRow(
            page: page,
            pageIndex: pageIndex >= 0 ? pageIndex : i,
            section: section,
          ),
        );
      }
    }
    return list;
  }

  Future<void> _openSection(StaticSection section) async {
    if (!widget.canEdit) {
      ToastService().showErrorGlobal('شما اجازه ویرایش محتوای ثابت را ندارید.');
      return;
    }
    // فهرست static-sections فقط خلاصه می‌فرستد؛ body کامل را قبل از فرم می‌گیریم.
    var sectionToEdit = section;
    final existing = section.editablePost;
    if (existing != null && existing.id > 0) {
      final detail = await _service.getPost(existing.id);
      if (!mounted) return;
      if (detail['success'] == true && detail['data'] is BlogPost) {
        sectionToEdit = section.copyWithPost(detail['data'] as BlogPost);
      }
    }
    final changed = await showStaticContentDialog(
      context,
      sectionToEdit,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (changed == true && mounted) {
      await load();
      widget.onContentChanged?.call();
    }
  }

  Future<void> _clearFilters() async {
    _searchCtrl.clear();
    setState(() {
      _statusFilter = 'همه';
      _search = '';
      _channelFilter = 'site';
      _selectedPageId = _defaultPageForChannel('site');
    });
    await load();
  }

  /// آیا این بخش برای محدودهٔ فعلی نسخهٔ اختصاصی ندارد و می‌شود یکی ساخت؟
  /// (روی دامنهٔ سراسری این دکمه معنا ندارد؛ خودِ همان ردیف اختصاصی است.)
  bool _needsOwnCopy(StaticSection section) {
    return widget.canEdit &&
        !_scope.isGlobal &&
        _scope.canWrite &&
        section.overridePost == null &&
        section.post != null &&
        (section.post?.key?.isNotEmpty ?? false);
  }

  /// «ساخت نسخه برای این مرکز/منطقه» — پیش از ویرایش، کپی اختصاصی می‌سازد
  /// تا پیش‌فرض سراسری (یا محدودهٔ والد) دست‌نخورده بماند.
  Future<void> _makeOwnCopy(StaticSection section) async {
    final post = section.post;
    if (post == null || _copyBusyKey != null) return;
    setState(() => _copyBusyKey = section.key);
    // همان محدوده‌ای که پنل رویش نمایش داده شده (برای ادمین چندمرکزی ضروری است)
    final result = await _service.copySectionToScope(
      post.id,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    setState(() => _copyBusyKey = null);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        result['created'] == true
            ? 'نسخهٔ اختصاصی «${_scope.label}» ساخته شد؛ اکنون قابل ویرایش است.'
            : 'نسخهٔ اختصاصی همین محدوده از قبل وجود دارد.',
      );
      await load();
      widget.onContentChanged?.call();
      return;
    }
    ToastService().showErrorGlobal(
      result['error']?.toString() ?? 'خطا در ساخت نسخهٔ اختصاصی',
    );
  }

  @override
  Widget build(BuildContext context) {
    // جهت RTL مطمئن: صفحهٔ میزبان همیشه RTL است، اما پنل باید مستقل از
    // محل استفاده هم درست render شود (تست‌ها).
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow =
              constraints.maxWidth < AdminTokens.filterWrapBreakpoint;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _PagePill(
                              key: const ValueKey('static-channel-app'),
                              label: 'اپ',
                              icon: Icons.phone_android_rounded,
                              selected: _channelFilter == 'app',
                              onTap: () => _selectChannel('app'),
                            ),
                            const SizedBox(width: 8),
                            _PagePill(
                              key: const ValueKey('static-channel-site'),
                              label: 'سایت',
                              icon: Icons.language_rounded,
                              selected: _channelFilter == 'site',
                              onTap: () => _selectChannel('site'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!_scope.isGlobal) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: _ToneChip(
                          label: 'محدودهٔ شما: ${_scope.label}',
                          tone: KpiTone.teal,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_channelFilter != 'app')
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: _PagePillsRow(
                    pages: _visiblePages,
                    selectedId: _selectedPageId,
                    onSelect: _selectPage,
                    showAll: false,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: AdminFilterBar(
                  narrow: narrow,
                  children: [
                    SizedBox(
                      width: 140,
                      child: AdminDropdown<String>(
                        value: _statusFilter,
                        items: const [
                          ('همه', 'همه وضعیت‌ها'),
                          ('منتشر شده', 'منتشر شده'),
                          ('پیش‌نویس', 'پیش‌نویس'),
                        ],
                        onChanged: (v) =>
                            setState(() => _statusFilter = v ?? 'همه'),
                      ),
                    ),
                    // در حالت wide، فیلد جستجو با Expanded محدود می‌شود تا
                    // عرض نامحدود (unbounded) نگیرد.
                    if (narrow)
                      AdminSearchField(
                        controller: _searchCtrl,
                        hint: 'جستجو عنوان / کلید (مثل web_home)…',
                        width: 280,
                        onChanged: (v) => setState(() => _search = v),
                      )
                    else
                      Expanded(
                        child: AdminSearchField(
                          controller: _searchCtrl,
                          hint: 'جستجو عنوان / کلید (مثل web_home)…',
                          onChanged: (v) => setState(() => _search = v),
                        ),
                      ),
                    AdminButton(
                      label: 'پاک کردن',
                      icon: Icons.refresh_rounded,
                      kind: AdminButtonKind.ghost,
                      onPressed: _clearFilters,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _rows.isEmpty
                        ? const AdminEmptyState(
        title: 'بخشی یافت نشد',
                            subtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
                          )
                        : AdminTableBox(
                            minRowWidth: 1220,
                            columns: const [
                              AdminColumn('تصویر', flex: 2),
                              AdminColumn('عنوان بخش', flex: 6),
                              AdminColumn('صفحه', flex: 2,
                                  alignment: AlignmentDirectional.center),
                              AdminColumn('نوع محتوا', flex: 2,
                                  alignment: AlignmentDirectional.center),
                              AdminColumn('محدوده', flex: 2,
                                  alignment: AlignmentDirectional.center),
                              AdminColumn('وضعیت', flex: 2,
                                  alignment: AlignmentDirectional.center),
                              AdminColumn('عملیات', flex: 3),
                            ],
                            rows: [for (final r in _rows) _buildRow(r)],
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  AdminRowData _buildRow(_SectionRow row) {
    final section = row.section;
    return AdminRowData(
      onTap: () => _openSection(section),
      // تصویر در کارت موبایل — همان تامبنیلِ ستون «تصویر».
      image: _SectionThumbnail(section: section),
      mobile: [
        AdminMobileField('عنوان', section.title),
        AdminMobileField('وضعیت', _statusBadge(section)),
        AdminMobileField('محدوده', _scopeBadge(section)),
        AdminMobileField('صفحه', _pageLabel(row.page.title)),
        AdminMobileField('نوع', _typeLabelOf(section)),
        if (section.description.isNotEmpty)
          AdminMobileField('توضیح', section.description),
      ],
      cells: [
        _SectionThumbnail(section: section),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              section.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminCellStyle(bold: true),
            ),
            if (section.description.isNotEmpty)
              Text(
                _previewText(section),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminSoftCellStyle(),
              ),
          ],
        ),
        _ToneChip(label: _pageLabel(row.page.title), tone: _pageTone(row.pageIndex)),
        Text(_typeLabelOf(section), style: adminCellStyle()),
        _scopeBadge(section),
        _statusBadge(section),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_needsOwnCopy(section)) ...[
              AdminRowActionIcon(
                icon: Icons.content_copy_rounded,
                tooltip: 'ساخت نسخه اختصاصی برای ${_scope.label}',
                enabled: _copyBusyKey == null,
                onTap: () => _makeOwnCopy(section),
              ),
              const SizedBox(width: 6),
            ],
            widget.canEdit
                ? AdminRowActionIcon(
                    icon: Icons.edit_outlined,
                    tooltip: _needsOwnCopy(section)
                        ? 'ویرایش (با ذخیره، نسخهٔ اختصاصی این محدوده ساخته می‌شود)'
                        : 'ویرایش',
                    onTap: () => _openSection(section),
                  )
                : const AdminRowActionIcon(
                    icon: Icons.lock_outline_rounded,
                    tooltip: 'فقط مشاهده',
                  ),
          ],
        ),
      ],
    );
  }

  // ── کمکی‌های محدوده (scoped content) ──

  /// بج محدودهٔ محتوای نمایش‌داده‌شده: نسخهٔ خودِ این مرکز/منطقه، یا یک
  /// پیش‌فرض از محدودهٔ بالاتر (سراسری/منطقهٔ والد) که فقط خواندنی است.
  Widget _scopeBadge(StaticSection section) {
    final own = section.overridePost;
    if (own != null) {
      return _ToneChip(
        label: own.scopeLabel.isEmpty ? 'اختصاصی این محدوده' : own.scopeLabel,
        tone: KpiTone.teal,
      );
    }
    final post = section.post;
    if (post == null) {
      return const _ToneChip(label: 'بدون محتوا', tone: KpiTone.blue);
    }
    if (_scope.isGlobal) {
      return const _ToneChip(label: 'سراسری', tone: KpiTone.blue);
    }
    // دامنهٔ مدیر مرکز/منطقه است ولی ردیف از محدودهٔ بالاتر آمده → read-only
    final kind = post.scopeKind;
    final String label;
    if (kind == 'region') {
      label = post.scopeLabel.isEmpty
          ? 'پیش‌فرض موسسه'
          : 'پیش‌فرض ${post.scopeLabel}';
    } else if (kind == 'center') {
      label = post.scopeLabel.isEmpty ? 'محدودهٔ دیگر' : post.scopeLabel;
    } else {
      label = 'پیش‌فرض سراسری';
    }
    return _ToneChip(label: label, tone: KpiTone.orange);
  }

  // ── کمکی‌های محتوا ──

  /// بج وضعیت از کیت مشترک commerce (سبک تخفیف‌ها): فعال/پیش‌نویس/خالی.
  Widget _statusBadge(StaticSection section) {
    final post = section.post;
    if (post == null) {
      return const _ToneChip(label: 'خالی', tone: KpiTone.blue);
    }
    return CommerceStatusBadge(status: post.isActive ? 'ACTIVE' : 'DRAFT');
  }

  /// برچسب نوع بخش: اعلامی بک‌اند اگر رسیده باشد، وگرنه برچسب محلی (قانون #۶۲)
  String _typeLabelOf(StaticSection section) {
    final label = _typeLabels[section.key]?.trim();
    if (label != null && label.isNotEmpty) return label;
    return section.type.label;
  }

  /// یک خط پیش‌نمایش متن بخش زیر عنوان
  String _previewText(StaticSection section) {
    final post = section.post;
    if (post == null) return section.description;
    switch (section.type) {
      case ContentPresentationType.imageTrio:
        return post.images.isNotEmpty
            ? '${post.images.length} تصویر ثبت شده'
            : 'تصویری انتخاب نشده است';
      case ContentPresentationType.image:
        final summary = post.summary ?? '';
        return summary.isNotEmpty ? summary : 'تصویر ثبت شده است';
      default:
        final plain = BlogHtmlDocument.plainText(post.body);
        return plain.isEmpty ? (post.summary ?? section.description) : plain;
    }
  }
}

// ============================================================
// 🧩 اجزای محلی — فقط آنچه در کیت معادل ندارد (توکن‌ها از AdminTokens)
// ============================================================

/// بج تون‌دار — رنگ‌هایش همان جفت‌های KpiTone کیت است.
class _ToneChip extends StatelessWidget {
  const _ToneChip({required this.label, required this.tone});

  final String label;
  final KpiTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = AdminKpiData(
      label: '',
      value: '',
      icon: Icons.circle,
      tone: tone,
    ).colors(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AdminText.ts(AdminText.field, FontWeight.w600, fg),
      ),
    );
  }
}

/// ردیف چیپ صفحه‌ها — «همهٔ صفحه‌ها» یک‌جا + هر صفحه (قانون #۱۸).
class _PagePillsRow extends StatelessWidget {
  const _PagePillsRow({
    required this.pages,
    required this.selectedId,
    required this.onSelect,
    this.showAll = true,
  });

  final List<StaticPage> pages;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    final known = pages.any((p) => p.id == selectedId);
    final selected = known
        ? selectedId
        : (showAll ? 'all' : (pages.isEmpty ? selectedId : pages.first.id));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (showAll)
            _PagePill(
              key: const ValueKey('static-pill-all'),
              label: 'همهٔ صفحه‌ها',
              icon: Icons.dashboard_rounded,
              selected: selected == 'all',
              onTap: () => onSelect('all'),
            ),
          for (final page in pages) ...[
            if (showAll || page != pages.first) const SizedBox(width: 8),
            _PagePill(
              key: ValueKey('static-pill-${page.id}'),
              label: _pageLabel(page.title),
              icon: _pageIcon(page.icon),
              selected: selected == page.id,
              onTap: () => onSelect(page.id),
            ),
          ],
        ],
      ),
    );
  }

  // نگاشت آیکون صفحات (همان نام‌های Material رجیستری بک‌اند)
  IconData _pageIcon(String name) {
    switch (name) {
      case 'home':
        return Icons.home_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'info':
        return Icons.info_outline_rounded;
      case 'workspace_premium':
        return Icons.workspace_premium_rounded;
      case 'support_agent':
        return Icons.support_agent_rounded;
      case 'security':
        return Icons.security_rounded;
      case 'account_circle':
        return Icons.account_circle_rounded;
      case 'deployed_code':
        return Icons.web_outlined;
      case 'menu_book':
        return Icons.menu_book_rounded;
      case 'language':
        return Icons.language_rounded;
      default:
        return Icons.language_rounded;
    }
  }
}

/// چیپ صفحه — با توکن‌های کیت ادمین.
class _PagePill extends StatefulWidget {
  const _PagePill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PagePill> createState() => _PagePillState();
}

class _PagePillState extends State<_PagePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: widget.selected
            ? AdminTokens.bluePale
            : _hovered
                ? AdminTokens.headerBg
                : AdminTokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
            color: widget.selected
                ? AdminTokens.blue
                : _hovered
                    ? AdminTokens.blue.withValues(alpha: 0.45)
                    : AdminTokens.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.icon,
                  size: 16,
                  color: widget.selected ? AdminTokens.blue : AdminTokens.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: AdminText.ts(
                    AdminText.button,
                    FontWeight.w700,
                    widget.selected ? AdminTokens.blue : AdminTokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// بندانگشتی تصویر بخش (فیلد جدا در کیت ندارد؛ رنگ‌ها از AdminTokens).
class _SectionThumbnail extends StatelessWidget {
  const _SectionThumbnail({required this.section});

  final StaticSection section;

  String? get _url {
    final post = section.post;
    if (post == null) return null;
    if (section.type == ContentPresentationType.imageTrio) {
      return post.images.isNotEmpty
          ? MediaUrl.resolve(post.images.first.imageUrl)
          : null;
    }
    return MediaUrl.resolve(post.coverImage);
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 112,
        height: 65,
        color: AdminTokens.bluePale,
        alignment: Alignment.center,
        child: url == null
            ? const Icon(Icons.image_outlined,
                size: 22, color: AdminTokens.muted)
            : CachedNetImage(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.image_outlined,
                    size: 22,
                    color: AdminTokens.muted),
              ),
      ),
    );
  }
}
