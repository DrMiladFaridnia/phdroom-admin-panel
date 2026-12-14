// lib/app/pages/story_admin/stories_admin_view.dart
//
// «مدیریت استوری‌ها» — سوار بر Admin UI Kit (مرجع: صفحهٔ تخفیف‌ها). سه قانون
// این صفحه را می‌سازد:
// ۱) صفحه‌بندی و همهٔ فیلترها سمت سرور اجرا می‌شوند؛ فلاتر فقط کلیدهای
//    `StoryListFilter` را می‌فرستد و هیچ ردیفی را محلی حذف نمی‌کند.
// ۲) هیچ برچسبی از کلاینت ساخته نمی‌شود: واژگان فهرست‌ها از `meta/`، برچسب
//    وضعیت از خودِ ردیف (`status_label`) و برچسب قلمرو از `scopes` سرور است.
// ۳) نوشتن فقط از راه گذارهای سرور (publish / unpublish / archive / duplicate /
//    delete) با `version` قفل خوش‌بینانه؛ انتشار پیش از تأیید، `publish-check`
//    را می‌خواند و blockerها را همان‌طور که سرور گفته نشان می‌دهد.
//    «بازنشر» = duplicate + بازهٔ زمانی تازه + publish (برای استوری منقضی).
//
// زمان‌بندی (شروع/پایان) عمداً در این فهرست نیست: آن فیلدها در ادیتور ویرایش
// می‌شوند و این‌جا فقط نمایش داده می‌شوند.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_dialogs.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_admin/story_admin_dialogs.dart';

class StoriesAdminView extends StatefulWidget {
  const StoriesAdminView({super.key});

  @override
  State<StoriesAdminView> createState() => _StoriesAdminViewState();
}

class _StoriesAdminViewState extends State<StoriesAdminView> {
  static const int _pageSize = 20;
  static const String _all = '*';

  final StoryApiService _api = StoryApiService();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  StoryScope _scope = StoryScope.none;
  StoryMeta? _meta;
  StoryAnalyticsOverview? _overview;
  List<StoryAdminRow> _rows = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';

  /// جلوی دوبار-لمسِ همان ردیف را می‌گیرد (گذارها idempotent نیستند).
  bool _busy = false;

  String? _fStatus;
  String? _fAudience;

  @override
  void initState() {
    super.initState();
    // قلمرو از همان جایی که ادیتور می‌خواند؛ سرور هویت را از توکن می‌شناسد و
    // این دو عدد فقط محدودهٔ نمایش را تنگ می‌کنند.
    final center = context.read<CenterProvider>();
    _scope = StoryScope(centerId: center.centerId, regionId: center.regionId);
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  StoryListFilter get _filter => StoryListFilter(
    status: _fStatus,
    audienceType: _fAudience,
    search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text,
    page: _page,
    pageSize: _pageSize,
  );

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final meta = _meta ?? await _api.meta(_scope);
      final page = await _api.listStories(_scope, filter: _filter);
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _rows = page.results;
        _total = page.count;
        _pages = page.totalPages < 1 ? 1 : page.totalPages;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'خطای ارتباط با سرور';
      });
    }
    unawaited(_loadOverview());
  }

  /// KPIهای تحلیلی فقط وقتی ساخته می‌شوند که سرور `analytics.view` را داده
  /// باشد؛ نبودشان فهرست را نمی‌شکند.
  Future<void> _loadOverview() async {
    if (_meta?.analytics.canView != true) return;
    try {
      final data = await _api.overview(scope: _scope);
      if (!mounted) return;
      setState(() => _overview = data);
    } on CommerceApiException {
      if (!mounted) return;
      setState(() => _overview = null);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() => _page = 1);
      unawaited(_load());
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = null;
      _fAudience = null;
      _page = 1;
    });
    unawaited(_load());
  }

  // ---------------------------------------------------------------------------
  //  عملیات ردیف
  // ---------------------------------------------------------------------------

  /// یک نوشتنِ کامل: درخواست سرور، تازه‌سازی فهرست در صورت موفقیت، و خطای
  /// سرور در همان گفتار مشترک (`code`های ماشین‌خوان).
  Future<T?> _mutate<T>(Future<T> Function() call) async {
    if (_busy) return null;
    _busy = true;
    try {
      final result = await call();
      if (!mounted) return result;
      await _load();
      return result;
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
      return null;
    } finally {
      _busy = false;
    }
  }

  Future<void> _createStory() async {
    await openSimpleStoryEditor(context);
    if (mounted) await _load();
  }

  /// استوری تازه از دیالوگ اول — اسلاید دوم روی استوری موجود ساخته نمی‌شود.
  Future<void> _addSlide(StoryAdminRow row) async {
    await openSimpleStoryEditor(context);
    if (mounted) await _load();
  }

  Future<void> _details(StoryAdminRow row) async {
    final meta = _meta;
    if (meta == null) return;
    final story = meta.story;
    final published = row.status == StoryStatusValue.published;
    await showStoryDetailsDialog(
      context,
      api: _api,
      scope: _scope,
      meta: meta,
      storyId: row.id,
      title: row.title,
      canEdit: story.canEdit,
      canPublish: story.can('publish') && !published && !row.isArchived,
      canRepublish: story.canAdd && !row.isArchived,
      canDelete: story.canDelete,
      onAddSlide: () => _addSlide(row),
      onPublish: () => _publish(row),
      onRepublish: () => _republish(row),
      onDelete: () => _delete(row),
    );
  }

  /// کپی ساختار + بازهٔ زمانی تازه + انتشار — برای استوری منقضی/قبلی.
  Future<void> _republish(StoryAdminRow row) async {
    final r = await showAdminConfirm(
      context,
      title: 'بازنشر استوری',
      message:
          'نسخهٔ تازه‌ای از «${row.title}» با بازهٔ زمانی جدید ساخته و منتشر شود؟',
      confirmLabel: 'بازنشر',
      icon: Icons.replay_rounded,
    );
    if (!r.confirmed) return;

    final result = await _mutate(() async {
      final copy = await _api.duplicate(row.id, _scope);
      final now = DateTime.now();
      var window = const Duration(days: 7);
      final starts = row.startsAt;
      final ends = row.endsAt;
      if (starts != null && ends != null) {
        final delta = ends.difference(starts);
        if (delta.inMinutes > 0) window = delta;
      }
      // عنوان بدون پسوند «(کپی)»؛ بازه از الان با همان طول قبلی (یا ۷ روز).
      final prepared = await _api.updateStory(
        copy.id,
        {
          'title': row.title,
          'starts_at': now.toUtc().toIso8601String(),
          'ends_at': now.add(window).toUtc().toIso8601String(),
          'version': copy.version,
        },
        _scope,
        patch: true,
      );
      return _api.publish(
        prepared.id,
        _scope,
        version: prepared.version,
      );
    });
    if (result != null && mounted) {
      CommerceErrorHandler.showSuccess(context, 'استوری بازنشر شد');
    }
  }

  List<AdminRowAction> _actionsFor(StoryAdminRow row) {
    final meta = _meta;
    if (meta == null) return const [];
    final story = meta.story;
    return [
      if (story.canAdd && !row.isArchived)
        AdminRowAction(
          label: 'بازنشر',
          icon: Icons.replay_rounded,
          onTap: () => _republish(row),
        ),
      if (story.canDelete)
        AdminRowAction(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          danger: true,
          onTap: () => _delete(row),
        ),
    ];
  }

  Future<void> _publish(StoryAdminRow row) async {
    StoryPublishCheck? check;
    try {
      check = await _api.publishCheck(row.id, _scope);
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
      return;
    }
    if (!mounted) return;
    if (!check.publishable) {
      await showStoryPublishBlockers(context, check.blockers);
      return;
    }
    final r = await showAdminConfirm(
      context,
      title: 'انتشار استوری',
      message: '«${row.title}» برای مخاطبان انتخاب‌شده منتشر شود؟',
      confirmLabel: 'انتشار',
      icon: Icons.cloud_upload_outlined,
    );
    if (!r.confirmed) return;
    await _mutate(() => _api.publish(row.id, _scope, version: row.version));
  }

  Future<void> _delete(StoryAdminRow row) async {
    final r = await showAdminConfirm(
      context,
      title: 'حذف استوری',
      message: '«${row.title}» و اسلایدهای آن حذف شوند؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!r.confirmed) return;
    await _mutate(() => _api.deleteStory(row.id, _scope));
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    final showAnalytics = meta != null && meta.analytics.canView;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'استوری‌ای یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید یا استوری تازه بسازید',
      kpis: [
        AdminKpiData(
          label: 'کل استوری‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.article_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'زنده',
          value: CommerceFormat.qty(
            _rows.where((row) => row.isPublishedLive).length,
          ),
          icon: Icons.play_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        if (showAnalytics)
          AdminKpiData(
            label: 'بازدید',
            value: CommerceFormat.qty(_overview?.views),
            icon: Icons.remove_red_eye_outlined,
            tone: KpiTone.teal,
          ),
        if (showAnalytics)
          AdminKpiData(
            label: 'پسندیدن',
            value: CommerceFormat.qty(_overview?.reactions),
            icon: Icons.favorite_outline,
            tone: KpiTone.pink,
          ),
      ],
      filter: meta == null
          ? null
          : LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
                return AdminFilterBar(
                  narrow: narrow,
                  children: narrow
                      ? _filterWidgets(meta, wide: false)
                      : _filterWidgets(meta, wide: true),
                );
              },
            ),
      child: meta == null
          ? const SizedBox.shrink()
          : AdminTableBox(
              minRowWidth: 1180,
              page: _page,
              pages: _pages,
              rangeText: _rangeLabel(),
              onPage: (p) {
                setState(() => _page = p);
                unawaited(_load());
              },
              columns: const [
                AdminColumn('عنوان', flex: 4),
                AdminColumn(
                  'وضعیت',
                  flex: 2,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn('مخاطب', flex: 2),
                AdminColumn(
                  'اسلاید',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn('بازهٔ نمایش', flex: 3),
                AdminColumn(
                  'عملیات',
                  flex: 2,
                  alignment: AlignmentDirectional.center,
                ),
              ],
              rows: [
                for (final row in _rows)
                  AdminRowData(
                    onTap: () => _details(row),
                    actions: _actionsFor(row),
                    image: _coverThumb(row),
                    mobile: [
                      AdminMobileField('عنوان', row.title),
                      AdminMobileField(
                        'وضعیت',
                        CommerceStatusBadge(
                          status: row.effectiveStatus,
                          label: row.effectiveStatusLabel,
                        ),
                      ),
                      AdminMobileField('مخاطب', row.audienceLabel),
                      AdminMobileField('بازه', _windowOf(row)),
                      AdminMobileField(
                        'اسلاید',
                        CommerceFormat.qty(row.slideCount),
                      ),
                    ],
                    cells: [
                      _titleCell(row),
                      CommerceStatusBadge(
                        status: row.effectiveStatus,
                        label: row.effectiveStatusLabel,
                      ),
                      Text(
                        row.audienceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminCellStyle(),
                      ),
                      Text(
                        CommerceFormat.qty(row.slideCount),
                        textAlign: TextAlign.center,
                        style: adminCellStyle(),
                      ),
                      Text(
                        _windowOf(row),
                        maxLines: 2,
                        style: adminCellStyle(),
                      ),
                      AdminRowActions(actions: _actionsFor(row)),
                    ],
                  ),
              ],
            ),
    );
  }

  String _placeOf(StoryAdminRow row) {
    final name = row.placeName.trim();
    if (name.isNotEmpty) return name;
    final meta = _meta;
    if (meta == null) return '';
    return meta.labelFor(meta.scopes, row.scope);
  }

  Widget _titleCell(StoryAdminRow row) {
    final place = _placeOf(row);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          row.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: adminCellStyle(bold: true),
        ),
        if (place.isNotEmpty)
          Text(
            place,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
        if (row.roleTargetIds.isNotEmpty)
          Text(
            '${row.roleTargetIds.length} نقش هدف',
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
      ],
    );
  }

  String _windowOf(StoryAdminRow row) {
    if (row.startsAt == null && row.endsAt == null) return 'بدون زمان‌بندی';
    final from = row.startsAt == null ? '—' : CommerceFormat.date(row.startsAt);
    final to = row.endsAt == null ? '—' : CommerceFormat.date(row.endsAt);
    return '$from تا $to';
  }

  Widget? _coverThumb(StoryAdminRow row) {
    final url = row.coverUrl?.trim();
    if (url == null || url.isEmpty) return null;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  List<Widget> _filterWidgets(StoryMeta meta, {required bool wide}) {
    final status = SizedBox(
      width: 150,
      child: AdminDropdown<String?>(
        value: _fStatus ?? _all,
        items: [
          (_all, 'همهٔ وضعیت‌ها'),
          for (final choice in meta.statuses) (choice.value, choice.label),
        ],
        onChanged: (v) {
          setState(() {
            _fStatus = v == _all ? null : v;
            _page = 1;
          });
          unawaited(_load());
        },
      ),
    );
    final audience = SizedBox(
      width: 150,
      child: AdminDropdown<String?>(
        value: _fAudience ?? _all,
        items: [
          (_all, 'همهٔ مخاطبان'),
          for (final choice in meta.audienceTypes) (choice.value, choice.label),
        ],
        onChanged: (v) {
          setState(() {
            _fAudience = v == _all ? null : v;
            _page = 1;
          });
          unawaited(_load());
        },
      ),
    );
    final search = AdminSearchField(
      controller: _searchCtrl,
      hint: 'جستجو در عنوان و توضیح...',
      onChanged: _onSearchChanged,
      width: wide ? null : 280,
    );
    final clear = AdminButton(
      label: 'پاک کردن',
      icon: Icons.refresh_rounded,
      kind: AdminButtonKind.ghost,
      onPressed: _clearFilters,
    );
    final create = meta.story.canAdd
        ? AdminButton(label: 'استوری تازه', onPressed: _createStory)
        : const SizedBox.shrink();
    return wide
        ? [status, audience, Expanded(child: search), clear, create]
        : [status, audience, search, clear, create];
  }
}
