// lib/app/pages/matchmaking/views/workflow/workflows_admin_view.dart
// «مدیریت گردش‌کارها» — جدول خطیِ گردش‌کارهای دامنهٔ جاری.
// ویرایش جای خود انجام نمی‌شود: اگر گردش‌کاری پرونده‌ای را داشته باشد
// بک‌اند نسخهٔ تازه می‌سازد و پرونده‌های قدیمی روی نسخهٔ خودشان می‌مانند.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_form_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_steps_dialog.dart';

class WorkflowsAdminView extends StatefulWidget {
  const WorkflowsAdminView({super.key});

  @override
  State<WorkflowsAdminView> createState() => _WorkflowsAdminViewState();
}

class _WorkflowsAdminViewState extends State<WorkflowsAdminView> {
  List<WorkflowModel> _workflows = const [];
  List<WorkflowFeatureModel> _features = const [];

  /// گردش‌کار مؤثر دامنه — فقط برای بج «ارث‌بری از مدیریت کل».
  bool _inherited = false;

  bool _loading = true;
  bool _busy = false;
  String _error = '';
  String _fStatus = 'ALL';
  String _search = '';
  Timer? _debounce;

  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  (int, int) _scope() {
    final provider = context.read<CenterProvider>();
    return (provider.centerId, provider.regionId);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final (centerId, regionId) = _scope();
    final service = WorkflowAdminService();
    try {
      // از «مدیریت کل» گردش‌کارهای همهٔ مناطق هم خوانده می‌شود؛ بدون این
      // پرچم فیلتر region_id=0 ردیف‌های منطقه (region>0) را حذف می‌کند.
      final rows = await service.list(
        centerId: centerId,
        regionId: regionId,
        allRegions: context.read<CenterProvider>().isGlobalScope,
      );
      final features = await service.features(
        centerId: centerId,
        regionId: regionId,
      );
      EffectiveWorkflow? effective;
      try {
        effective = await service.effective(
          centerId: centerId,
          regionId: regionId,
        );
      } on CommerceApiException {
        // نداشتن گردش‌کار مؤثر صفحه را نمی‌شکند؛ فقط بج ارث‌بری نمی‌آید.
      }
      if (!mounted) return;
      setState(() {
        _workflows = rows;
        _features = features;
        _inherited = effective?.inherited ?? false;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  List<WorkflowModel> get _rows {
    final q = _search.trim().toLowerCase();
    return _workflows.where((w) {
      if (_fStatus == 'ACTIVE' && !w.isActive) return false;
      if (_fStatus == 'INACTIVE' && w.isActive) return false;
      if (q.isEmpty) return true;
      return w.title.toLowerCase().contains(q) ||
          w.scopeLabel.contains(q) ||
          '${w.id}'.contains(q);
    }).toList();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _search = value);
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _search = '';
      _fStatus = 'ALL';
    });
  }

  // ------------------------------------------------------------ دیالوگ‌ها
  Future<void> _create() async {
    final provider = context.read<CenterProvider>();
    final (centerId, regionId) = _scope();
    final ok = await showWorkflowCreateDialog(
      context,
      features: _features,
      workflows: _workflows,
      centerId: centerId,
      regionId: regionId,
      isGlobalScope: provider.isGlobalScope,
    );
    if (ok == true) await _load();
  }

  Future<void> _editTitle(WorkflowModel w) async {
    final (centerId, regionId) = _scope();
    final ok = await showWorkflowEditDialog(
      context,
      workflow: w,
      centerId: centerId,
      regionId: regionId,
    );
    if (ok == true) await _load();
  }

  Future<void> _steps(WorkflowModel w) async {
    final (centerId, regionId) = _scope();
    final ok = await showWorkflowStepsDialog(
      context,
      workflowId: w.id,
      centerId: centerId,
      regionId: regionId,
    );
    if (ok == true) await _load();
  }

  // ------------------------------------------------------------ اکشن‌ها
  Future<void> _clone(WorkflowModel w) async {
    final r = await showAdminConfirm(
      context,
      title: 'شخصی‌سازی از روی این گردش‌کار',
      message:
          'یک نسخهٔ تازه از «${w.title}» در دامنهٔ شما ساخته و فعال شود؟ '
          'گردش‌کار مبدأ دست‌نخورده می‌ماند.',
      confirmLabel: 'کلون کن',
      icon: Icons.copy_all_outlined,
    );
    if (!r.confirmed || !mounted) return;
    final (centerId, regionId) = _scope();
    await _run(
      () => WorkflowAdminService().clone(
        w.id,
        centerId: centerId,
        regionId: regionId,
      ),
      'گردش‌کار کلون شد',
    );
  }

  Future<void> _activate(WorkflowModel w) async {
    final r = await showAdminConfirm(
      context,
      title: 'فعال کردن گردش‌کار',
      message: '«${w.title}» فعال شود؟ پرونده‌های تازه از همین گردش‌کار شروع '
          'می‌کنند و پرونده‌های جاری روی گردش‌کار خودشان می‌مانند.',
      confirmLabel: 'فعال کن',
      icon: Icons.play_circle_outline_rounded,
    );
    if (!r.confirmed || !mounted) return;
    final (centerId, regionId) = _scope();
    await _run(
      () => WorkflowAdminService()
          .activate(w.id, centerId: centerId, regionId: regionId),
      'گردش‌کار فعال شد',
    );
  }

  Future<void> _deactivate(WorkflowModel w) async {
    final r = await showAdminConfirm(
      context,
      title: 'غیرفعال کردن گردش‌کار',
      message: w.isCenterScoped
          ? '«${w.title}» غیرفعال شود؟ پرونده‌های تازهٔ این مرکز از گردش‌کار '
                'مدیریت کل ارث می‌برند.'
          : '«${w.title}» غیرفعال شود؟ تا گردش‌کار فعال دیگری نسازید پروندهٔ '
                'تازه‌ای در این دامنه شروع نمی‌شود.',
      confirmLabel: 'غیرفعال کن',
      danger: true,
      icon: Icons.power_settings_new_rounded,
    );
    if (!r.confirmed || !mounted) return;
    final (centerId, regionId) = _scope();
    await _run(
      () => WorkflowAdminService()
          .deactivate(w.id, centerId: centerId, regionId: regionId),
      'گردش‌کار غیرفعال شد',
    );
  }

  /// اکشن نوشتنی با گارد دوتایی‌کلیک و پیامِ خطای بک‌اند (فارسی).
  Future<void> _run(
    Future<WorkflowModel> Function() action,
    String successMessage,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await action();
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(
        context,
        result.replacesOlder
            ? '$successMessage — گردش‌کار قبلی در حال استفاده بود، پس نسخهٔ '
                  'تازه ساخته شد'
            : successMessage,
      );
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'گردش‌کاری در این دامنه نیست',
      emptySubtitle: _inherited
          ? 'این مرکز گردش‌کار اختصاصی ندارد؛ پرونده‌های تازه از مدیریت کل ارث '
                'می‌برند. برای شخصی‌سازی یک گردش‌کار بسازید.'
          : 'برای شروع یک گردش‌کار بسازید',
      kpis: [
        AdminKpiData(
          label: 'کل گردش‌کارها',
          value: CommerceFormat.qty(_workflows.length),
          icon: Icons.account_tree_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(_workflows.where((w) => w.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در حال استفاده',
          value: CommerceFormat.qty(_workflows.where((w) => w.inUse).length),
          icon: Icons.folder_shared_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'ارث‌بری از مدیریت کل',
          value: _inherited ? 'بله' : 'خیر',
          icon: Icons.call_merge,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('ALL', 'همه وضعیت‌ها'),
                ('ACTIVE', 'فعال'),
                ('INACTIVE', 'غیرفعال'),
              ],
              onChanged: (v) => setState(() => _fStatus = v ?? 'ALL'),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان یا شناسه...',
            onChanged: _onSearchChanged,
            width: narrow ? 280 : null,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: [
              status,
              Expanded(child: search),
              AdminButton(
                label: 'پاک کردن',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _clearFilters,
              ),
              AdminButton(
                label: 'ایجاد گردش‌کار',
                onPressed: _busy ? null : _create,
              ),
            ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1180,
        columns: const [
          AdminColumn('گردش‌کار', flex: 3),
          AdminColumn('دامنه', flex: 2),
          AdminColumn('وضعیت', flex: 2,
              alignment: AlignmentDirectional.center),
          AdminColumn('مراحل فعال', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('در حال استفاده', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('زنجیرهٔ فعال', flex: 5),
          AdminColumn('عملیات', flex: 4,
              alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final w in _rows)
            AdminRowData(
              onTap: () => _steps(w),
              mobile: [
                AdminMobileField('گردش‌کار', w.title),
                AdminMobileField('دامنه', w.scopeLabel),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                      status: w.isActive ? 'ACTIVE' : 'INACTIVE'),
                ),
                AdminMobileField(
                    'مراحل', '${w.enabledCount} از ${w.steps.length}'),
                AdminMobileField('زنجیره', _chainText(w)),
              ],
              cells: [
                Text(w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                Text(w.scopeLabel, style: adminCellStyle()),
                CommerceStatusBadge(
                    status: w.isActive ? 'ACTIVE' : 'INACTIVE'),
                Text('${CommerceFormat.qty(w.enabledCount)} از '
                    '${CommerceFormat.qty(w.steps.length)}',
                    style: adminCellStyle()),
                SaTrueFalseDot(ok: w.inUse),
                Text(_chainText(w),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle()),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.task,
                      tooltip: 'مدیریت مراحل',
                      onTap: () => _steps(w),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.edit,
                      tooltip: 'ویرایش عنوان',
                      onTap: () => _editTitle(w),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: Icons.copy_all_outlined,
                      tooltip: 'شخصی‌سازی (کلون)',
                      onTap: () => _clone(w),
                    ),
                    const SizedBox(width: 5),
                    if (w.isActive)
                      AdminRowActionIcon(
                        icon: IconsaxPlusLinear.toggle_off,
                        tooltip: 'غیرفعال کردن',
                        isDelete: true,
                        enabled: !_busy,
                        onTap: _busy ? null : () => _deactivate(w),
                      )
                    else
                      AdminRowActionIcon(
                        icon: Icons.play_circle_outline_rounded,
                        tooltip: 'فعال کردن',
                        enabled: !_busy,
                        onTap: _busy ? null : () => _activate(w),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// زنجیرهٔ خطی ویژگی‌های فعال — ترتیب را بک‌اند تعیین کرده است.
  String _chainText(WorkflowModel w) {
    final steps = w.enabledSteps;
    if (steps.isEmpty) return '—';
    return steps.map((s) => s.featureTitle).join(' ← ');
  }
}
