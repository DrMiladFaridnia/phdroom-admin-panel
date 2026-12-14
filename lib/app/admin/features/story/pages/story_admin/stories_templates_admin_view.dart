// lib/app/pages/story_admin/stories_templates_admin_view.dart
//
// «قالب‌های استوری» — همان Admin UI Kitِ صفحهٔ استوری‌ها، با یک تفاوت: هیچ
// عملیاتی در کلاینت ساخته نمی‌شود. فعال/غیرفعال با `PATCH` همان رکورد است،
// حذف پیامِ خودِ سرور را می‌گوید (قالب استفاده‌شده غیرفعال می‌شود، نه حذف)،
// و محتوا تنها از مسیر «قالب از اسلاید» وارد کتابخانه می‌شود.
//
// فیلترها (دسته + جستجو) و صفحه‌بندی سمت سرور اجرا می‌شوند.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_admin/story_template_admin_dialogs.dart';

class StoriesTemplatesAdminView extends StatefulWidget {
  const StoriesTemplatesAdminView({super.key});

  @override
  State<StoriesTemplatesAdminView> createState() =>
      _StoriesTemplatesAdminViewState();
}

class _StoriesTemplatesAdminViewState extends State<StoriesTemplatesAdminView> {
  static const int _pageSize = 20;
  static const String _all = '*';

  final StoryApiService _api = StoryApiService();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  StoryScope _scope = StoryScope.none;
  StoryMeta? _meta;
  List<StoryTemplate> _rows = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  bool _busy = false;

  String? _fCategory;

  @override
  void initState() {
    super.initState();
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final meta = _meta ?? await _api.meta(_scope);
      final page = await _api.listTemplatesPage(
        _scope,
        category: _fCategory,
        search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text,
        page: _page,
        pageSize: _pageSize,
      );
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
      _fCategory = null;
      _page = 1;
    });
    unawaited(_load());
  }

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

  Future<void> _edit(StoryTemplate template) async {
    final meta = _meta;
    if (meta == null) return;
    final saved = await showTemplateFormDialog(
      context,
      api: _api,
      scope: _scope,
      meta: meta,
      template: template,
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _create() async {
    final meta = _meta;
    if (meta == null) return;
    final created = await showTemplateFromSlideDialog(
      context,
      api: _api,
      scope: _scope,
      meta: meta,
    );
    if (created == true && mounted) await _load();
  }

  Future<void> _preview(StoryTemplate template) async {
    final meta = _meta;
    if (meta == null) return;
    await showTemplatePreviewDialog(context, template: template, meta: meta);
  }

  Future<void> _toggleActive(StoryTemplate template) async {
    await _mutate(
      () => _api.updateTemplate(template.id, {
        'is_active': !template.isActive,
      }, _scope),
    );
  }

  Future<void> _delete(StoryTemplate template) async {
    final used = template.storyCount > 0;
    final r = await showAdminConfirm(
      context,
      title: used ? 'غیرفعال کردن قالب' : 'حذف قالب',
      message: used
          ? '«${template.title}» '
                '${CommerceFormat.qty(template.storyCount)} استوری ساخته دارد؛ '
                'سرور آن را غیرفعال می‌کند (حذف سخت فقط برای قالب بی‌استوری).'
          : '«${template.title}» از کتابخانه حذف شود؟',
      confirmLabel: used ? 'غیرفعال کن' : 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!r.confirmed) return;
    if (used) {
      await _toggleActive(template);
      return;
    }
    await _mutate(() => _api.deleteTemplate(template.id, _scope));
  }

  List<AdminRowAction> _actions(StoryTemplate template) {
    final meta = _meta;
    if (meta == null) return const [];
    final tpl = meta.template;
    return [
      AdminRowAction(
        label: 'پیش‌نمایش',
        icon: Icons.visibility_outlined,
        onTap: () => _preview(template),
      ),
      if (tpl.canEdit)
        AdminRowAction(
          label: 'ویرایش',
          icon: Icons.edit_outlined,
          onTap: () => _edit(template),
        ),
      if (tpl.canEdit)
        AdminRowAction(
          label: template.isActive ? 'غیرفعال کردن' : 'فعال کردن',
          icon: template.isActive
              ? Icons.power_settings_new_rounded
              : Icons.play_circle_outline_rounded,
          onTap: () => _toggleActive(template),
        ),
      if (tpl.canDelete)
        AdminRowAction(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          danger: true,
          onTap: () => _delete(template),
        ),
    ];
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} قالب';
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'قالبی یافت نشد',
      emptySubtitle: 'دسته یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل قالب‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.dashboard_customize_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال (همین صفحه)',
          value: CommerceFormat.qty(_rows.where((row) => row.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'ویژه (همین صفحه)',
          value: CommerceFormat.qty(
            _rows.where((row) => row.isFeatured).length,
          ),
          icon: Icons.star_outline_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'استوری‌های ساخته‌شده',
          value: CommerceFormat.qty(
            _rows.fold<int>(0, (sum, row) => sum + row.storyCount),
          ),
          icon: Icons.auto_awesome_outlined,
          tone: KpiTone.purple,
          note: 'جمع همین صفحه',
        ),
      ],
      filter: meta == null
          ? null
          : LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
                final category = SizedBox(
                  width: 170,
                  child: AdminDropdown<String?>(
                    value: _fCategory ?? _all,
                    items: [
                      (_all, 'همهٔ دسته‌ها'),
                      for (final choice in meta.templateCategories)
                        (choice.value, choice.label),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _fCategory = v == _all ? null : v;
                        _page = 1;
                      });
                      unawaited(_load());
                    },
                  ),
                );
                final search = AdminSearchField(
                  controller: _searchCtrl,
                  hint: 'جستجو در عنوان و توضیح قالب...',
                  onChanged: _onSearchChanged,
                  width: narrow ? 280 : null,
                );
                final clear = AdminButton(
                  label: 'پاک کردن',
                  icon: Icons.refresh_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: _clearFilters,
                );
                final create = meta.template.canAdd
                    ? AdminButton(
                        label: 'قالب از اسلاید',
                        icon: Icons.playlist_add_outlined,
                        onPressed: _create,
                      )
                    : const SizedBox.shrink();
                return AdminFilterBar(
                  narrow: narrow,
                  children: narrow
                      ? [category, search, clear, create]
                      : [category, Expanded(child: search), clear, create],
                );
              },
            ),
      child: meta == null
          ? const SizedBox.shrink()
          : AdminTableBox(
              minRowWidth: 1100,
              page: _page,
              pages: _pages,
              rangeText: _rangeLabel(),
              onPage: (p) {
                setState(() => _page = p);
                unawaited(_load());
              },
              columns: const [
                AdminColumn(
                  'تصویر',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn('عنوان', flex: 4),
                AdminColumn('دسته', flex: 2),
                AdminColumn(
                  'لایه',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn(
                  'کاربرد',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn(
                  'فعال',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn('به‌روزرسانی', flex: 2),
                AdminColumn(
                  'عملیات',
                  flex: 2,
                  alignment: AlignmentDirectional.center,
                ),
              ],
              rows: [
                for (final row in _rows)
                  AdminRowData(
                    onTap: () => _preview(row),
                    // تصویر در کارت موبایل — همان تامبنیلِ ستون «تصویر».
                    image: _thumb(row),
                    mobile: [
                      AdminMobileField('عنوان', row.title),
                      // بجِ وضعیت در فیلدِ دوم → سرِ کارت؛ بقیه در سطرهای
                      // کوچک و نوارِ اطلاعات می‌نشینند.
                      AdminMobileField(
                        'فعال',
                        CommerceStatusBadge(
                          status: row.isActive ? 'ACTIVE' : 'INACTIVE',
                        ),
                      ),
                      AdminMobileField('دسته', row.categoryLabel),
                      AdminMobileField(
                        'کاربرد',
                        CommerceFormat.qty(row.storyCount),
                      ),
                    ],
                    cells: [
                      _thumb(row),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            row.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: adminCellStyle(bold: true),
                          ),
                          if ((row.placeName.trim().isNotEmpty
                                  ? row.placeName.trim()
                                  : meta.labelFor(meta.scopes, row.scope))
                              .isNotEmpty)
                            Text(
                              row.placeName.trim().isNotEmpty
                                  ? row.placeName.trim()
                                  : meta.labelFor(meta.scopes, row.scope),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                AdminText.caption,
                                FontWeight.w500,
                                AdminTokens.muted,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        row.categoryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminCellStyle(),
                      ),
                      Text(
                        CommerceFormat.qty(row.doc.layers.length),
                        textAlign: TextAlign.center,
                        style: adminCellStyle(),
                      ),
                      Text(
                        CommerceFormat.qty(row.storyCount),
                        textAlign: TextAlign.center,
                        style: adminCellStyle(bold: true),
                      ),
                      _check(row.isActive),
                      Text(
                        CommerceFormat.date(row.updatedAt),
                        style: adminCellStyle(),
                      ),
                      AdminRowActions(actions: _actions(row)),
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _thumb(StoryTemplate row) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 34,
        height: 60,
        child: row.previewUrl == null
            ? const ColoredBox(color: Color(0xFF0B0F1A))
            : CachedNetImage(
                row.previewUrl!,
                width: 34,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF0B0F1A)),
              ),
      ),
    );
  }

  Widget _check(bool value) {
    return Icon(
      value ? Icons.check_circle_outline_rounded : Icons.remove_rounded,
      size: 18,
      color: value ? AdminTokens.green : AdminTokens.muted,
    );
  }
}
