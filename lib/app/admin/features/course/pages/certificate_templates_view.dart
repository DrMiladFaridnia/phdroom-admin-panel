// lib/app/pages/customer/certificate_templates_view.dart
//
// «قالب‌های گواهینامه» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها / قالب استوری).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_template_create_view.dart';

class CertificateTemplatesView extends StatefulWidget {
  const CertificateTemplatesView({super.key});

  @override
  State<CertificateTemplatesView> createState() =>
      _CertificateTemplatesViewState();
}

class _CertificateTemplatesViewState extends State<CertificateTemplatesView> {
  static const _pageSize = 20;

  final TextEditingController _searchCtrl = TextEditingController();
  final CertificateService _api = CertificateService();
  Timer? _debounce;

  List<CertificateTemplateModel> _rows = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  bool _forbidden = false;

  String _fStatus = 'همه';
  String _fOrientation = 'همه';
  String _fDefault = 'همه';

  @override
  void initState() {
    super.initState();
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
      _forbidden = false;
    });
    final result = await _api.getTemplates(
      search: _searchCtrl.text.trim(),
      status: switch (_fStatus) {
        'فعال' => 'active',
        'پیش‌نویس' => 'draft',
        'بایگانی' => 'archived',
        _ => null,
      },
      orientation: switch (_fOrientation) {
        'عمودی' => 'portrait',
        'افقی' => 'landscape',
        _ => null,
      },
      isDefault: switch (_fDefault) {
        'پیش‌فرض' => true,
        'غیر پیش‌فرض' => false,
        _ => null,
      },
      page: _page,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final pg = result['data'] as CoursePaginated<CertificateTemplateModel>;
      setState(() {
        _rows = pg.results;
        _total = pg.count;
        _pages = pg.totalPages < 1 ? 1 : pg.totalPages;
        _loading = false;
      });
    } else {
      final forbidden = result['statusCode'] == 403;
      setState(() {
        _loading = false;
        _forbidden = forbidden;
        _error = forbidden
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : (result['error']?.toString() ?? 'خطا در دریافت قالب‌ها');
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() => _page = 1);
      unawaited(_load());
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'همه';
      _fOrientation = 'همه';
      _fDefault = 'همه';
      _page = 1;
    });
    unawaited(_load());
  }

  Future<void> _createOrEdit([CertificateTemplateModel? existing]) async {
    final ok = await showCertificateTemplateCreateDialog(
      context,
      template: existing,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _openDesigner(CertificateTemplateModel t) async {
    context.push(
      '/customer-dashboard/certificate-designer',
      extra: {'templateId': t.id},
    );
  }

  Future<void> _preview(CertificateTemplateModel t) async {
    final controller = CertDesignerController(templateId: t.id);
    final ok = await controller.loadFromApi();
    if (!mounted) return;
    if (!ok) {
      ToastService().showErrorGlobal('خطا در بارگذاری پیش‌نمایش قالب');
      return;
    }
    await showCertPreviewDialog(context, controller);
  }

  Future<void> _toggleStatus(CertificateTemplateModel t) async {
    final result = await _api.setTemplateStatus(
      id: t.id,
      status: t.isActive ? 'draft' : 'active',
    );
    if (!mounted) return;
    if (result['success'] == true) {
      await _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در تغییر وضعیت',
      );
    }
  }

  Future<void> _setDefault(CertificateTemplateModel t) async {
    final result = await _api.setTemplateStatus(
      id: t.id,
      status: 'active',
      isDefault: true,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('قالب به‌عنوان پیش‌فرض تنظیم شد');
      await _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در تعیین پیش‌فرض',
      );
    }
  }

  Future<void> _delete(CertificateTemplateModel t) async {
    final r = await showAdminConfirm(
      context,
      title: 'حذف قالب',
      message:
          'آیا از حذف قالب «${t.title}» مطمئن هستید؟ این عملیات قابل بازگشت نیست.',
      confirmLabel: 'حذف قالب',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!r.confirmed) return;
    final result = await _api.deleteTemplate(t.id);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('قالب حذف شد');
      await _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف قالب',
      );
    }
  }

  List<AdminRowAction> _actions(CertificateTemplateModel t) => [
        AdminRowAction(
          label: 'پیش‌نمایش',
          icon: Icons.visibility_outlined,
          onTap: () => _preview(t),
        ),
        AdminRowAction(
          label: 'ویرایش',
          icon: Icons.edit_outlined,
          onTap: () => _createOrEdit(t),
        ),
        AdminRowAction(
          label: 'طراحی قالب',
          icon: Icons.design_services_outlined,
          onTap: () => _openDesigner(t),
        ),
        AdminRowAction(
          label: t.isActive ? 'غیرفعال کردن' : 'فعال کردن',
          icon: t.isActive
              ? Icons.power_settings_new_rounded
              : Icons.play_circle_outline_rounded,
          onTap: () => _toggleStatus(t),
        ),
        if (!t.isDefault)
          AdminRowAction(
            label: 'تعیین پیش‌فرض',
            icon: Icons.star_outline_rounded,
            onTap: () => _setDefault(t),
          ),
        AdminRowAction(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          danger: true,
          onTap: () => _delete(t),
        ),
      ];

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} قالب';
  }

  Widget _thumb(CertificateTemplateModel t) {
    final url = MediaUrl.resolve(t.background);
    final landscape = t.isLandscape;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: landscape ? 52 : 34,
        height: landscape ? 34 : 48,
        child: url == null || url.isEmpty
            ? ColoredBox(
                color: context.surfaceContainerHighest,
                child: Icon(
                  Icons.workspace_premium_outlined,
                  size: 16,
                  color: context.onSurfaceVariant,
                ),
              )
            : CachedNetImage(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: context.surfaceContainerHighest,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 16,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'قالبی یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید یا قالب جدید بسازید',
      kpis: [
        AdminKpiData(
          label: 'کل قالب‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.dashboard_customize_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال (همین صفحه)',
          value: CommerceFormat.qty(_rows.where((r) => r.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'افقی (همین صفحه)',
          value: CommerceFormat.qty(_rows.where((r) => r.isLandscape).length),
          icon: Icons.crop_landscape_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'پیش‌فرض',
          value: CommerceFormat.qty(_rows.where((r) => r.isDefault).length),
          icon: Icons.star_outline_rounded,
          tone: KpiTone.orange,
          note: 'همین صفحه',
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('پیش‌نویس', 'پیش‌نویس'),
                ('بایگانی', 'بایگانی'),
              ],
              onChanged: (v) {
                setState(() {
                  _fStatus = v ?? 'همه';
                  _page = 1;
                });
                unawaited(_load());
              },
            ),
          );
          final orientation = SizedBox(
            width: 130,
            child: AdminDropdown<String>(
              value: _fOrientation,
              items: const [
                ('همه', 'همه جهت‌ها'),
                ('عمودی', 'عمودی'),
                ('افقی', 'افقی'),
              ],
              onChanged: (v) {
                setState(() {
                  _fOrientation = v ?? 'همه';
                  _page = 1;
                });
                unawaited(_load());
              },
            ),
          );
          final isDefault = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fDefault,
              items: const [
                ('همه', 'همه قالب‌ها'),
                ('پیش‌فرض', 'پیش‌فرض'),
                ('غیر پیش‌فرض', 'غیر پیش‌فرض'),
              ],
              onChanged: (v) {
                setState(() {
                  _fDefault = v ?? 'همه';
                  _page = 1;
                });
                unawaited(_load());
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در عنوان قالب...',
            onChanged: _onSearchChanged,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final create = AdminButton(
            label: 'ایجاد قالب',
            onPressed: () => _createOrEdit(),
          );
          final actions = <Widget>[
            status,
            orientation,
            isDefault,
            if (!narrow) Expanded(child: search) else search,
            clear,
            if (!_forbidden) create,
          ];
          return AdminFilterBar(
            narrow: narrow,
            children: actions,
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1180,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          unawaited(_load());
        },
        columns: const [
          AdminColumn(
            'پیش‌نمایش',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn('عنوان', flex: 4),
          AdminColumn(
            'جهت',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'عناصر',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'فیلدها',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'پیش‌فرض',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'وضعیت',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final t in _rows)
            AdminRowData(
              onTap: () => _preview(t),
              image: _thumb(t),
              mobile: [
                AdminMobileField('عنوان', t.title),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: t.status.toUpperCase(),
                    label: t.statusLabel,
                  ),
                ),
                AdminMobileField(
                  'جهت',
                  t.isLandscape ? 'افقی' : 'عمودی',
                ),
                AdminMobileField(
                  'عناصر',
                  CommerceFormat.qty(t.elementsCount),
                ),
              ],
              cells: [
                _thumb(t),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: adminCellStyle(bold: true),
                    ),
                    if (t.description.trim().isNotEmpty)
                      Text(
                        t.description.trim(),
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
                  t.isLandscape ? 'افقی' : 'عمودی',
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(t.elementsCount),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(t.fieldsCount),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Icon(
                  t.isDefault
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 18,
                  color: t.isDefault ? AdminTokens.orange : AdminTokens.muted,
                ),
                CommerceStatusBadge(
                  status: t.status.toUpperCase(),
                  label: t.statusLabel,
                ),
                AdminRowActions(actions: _actions(t)),
              ],
            ),
        ],
      ),
    );
  }
}
