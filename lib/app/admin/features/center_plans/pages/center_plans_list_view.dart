import 'package:center_plans/center_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules.dart';

(Color, Color) _planStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'inactive':
      return (AdminTokens.border, AdminTokens.muted);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class _PlanStatusPill extends StatelessWidget {
  const _PlanStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _planStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        CenterPlansStrings.planStatusLabel(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class CenterPlansListView extends ConsumerStatefulWidget {
  const CenterPlansListView({super.key});

  @override
  ConsumerState<CenterPlansListView> createState() =>
      _CenterPlansListViewState();
}

class _CenterPlansListViewState extends ConsumerState<CenterPlansListView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<CenterPlanData> _rows = const [];
  List<CenterSubscriptionData> _subs = const [];
  final _searchCtrl = TextEditingController();
  String _statusFilter = _all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  (int, int)? _scopeOrNull() {
    if (!mounted) return null;
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canManageCenterPlansProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final repo = ref.read(centerPlansRepositoryProvider);
      final rows = await repo.listPlans(
        centerId: scope.$1,
        regionId: scope.$2,
      );
      var subs = <CenterSubscriptionData>[];
      try {
        subs = await repo.listSubscriptions(
          centerId: scope.$1,
          regionId: scope.$2,
          currentOnly: true,
        );
      } catch (_) {
        subs = const [];
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _subs = subs;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت پلن‌ها';
      });
    }
  }

  List<CenterPlanData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final modules =
          r.moduleNames.map(centerPlanModuleLabel).join(' ');
      return r.name.contains(q) || modules.contains(q);
    }).toList();
  }

  List<String> _quotaChips(CenterPlanData row) {
    final parts = <String>[];
    parts.add(
      row.maxCounselors == null
          ? 'مشاور: نامحدود'
          : 'مشاور: ${CommerceFormat.qty(row.maxCounselors!)}',
    );
    parts.add(
      row.maxBranches == null
          ? 'شعبه: نامحدود'
          : 'شعبه: ${CommerceFormat.qty(row.maxBranches!)}',
    );
    parts.add(
      row.monthlySessionQuota == null
          ? 'جلسه/ماه: نامحدود'
          : 'جلسه/ماه: ${CommerceFormat.qty(row.monthlySessionQuota!)}',
    );
    parts.add(
      row.documentStorageQuotaMb == null
          ? 'اسناد: نامحدود'
          : 'اسناد: ${CommerceFormat.qty(row.documentStorageQuotaMb!)}MB',
    );
    return parts;
  }

  String _groupSummary(CenterPlanData row) {
    final groups = centerPlanGroupsFor(row.moduleNames);
    if (groups.isEmpty) return 'بدون گروه ماژول';
    return groups.map((g) {
      final n =
          g.modules.where((m) => row.moduleNames.contains(m.code)).length;
      return '${g.titleFa} (${CommerceFormat.qty(n)})';
    }).join(' · ');
  }

  Future<void> _openCreateOrEdit({
    CenterPlanData? plan,
    bool duplicate = false,
  }) async {
    final body = await showCenterPlanFormDialog(
      context,
      initial: plan,
      duplicate: duplicate,
    );
    if (body == null || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final repo = ref.read(centerPlansRepositoryProvider);
      if (plan == null || duplicate) {
        await repo.createPlan(
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
        if (!mounted) return;
        ToastService().showSuccess(
          context,
          duplicate ? 'پلن کپی شد' : 'پلن مرکز ایجاد شد',
        );
      } else {
        await repo.updatePlan(
          plan.id,
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
        if (!mounted) return;
        ToastService().showSuccess(context, 'پلن مرکز به‌روز شد');
      }
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ذخیره پلن ناموفق بود');
    }
  }

  Future<void> _deactivate(CenterPlanData plan) async {
    if (!plan.isActive) {
      ToastService().showError(context, 'این پلن از قبل غیرفعال است');
      return;
    }
    final ok = await showAdminConfirm(
      context,
      title: 'غیرفعال‌سازی پلن',
      message:
          'پلن «${plan.name}» غیرفعال می‌شود و دیگر برای ثبت اشتراک جدید قابل انتخاب نیست.',
      confirmLabel: 'غیرفعال کن',
      danger: true,
      icon: Icons.pause_circle_outline,
    );
    if (!ok.confirmed || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(centerPlansRepositoryProvider).updatePlan(
            plan.id,
            centerId: scope.$1,
            regionId: scope.$2,
            body: {'status': 'inactive'},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پلن غیرفعال شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'غیرفعال‌سازی ناموفق بود');
    }
  }

  Future<void> _openChangeRequest(CenterPlanData plan) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'تغییر اشتراک مرکز',
      subtitle: plan.name,
      icon: Icons.workspace_premium_outlined,
      width: 500,
      height: 360,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'مدت: ${CommerceFormat.qty(plan.durationDays)} روز',
              style: adminCellStyle(),
            ),
            const SizedBox(height: 8),
            Text(_groupSummary(plan), style: adminCellStyle()),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final q in _quotaChips(plan))
                  _MetaChip(label: q, tone: AdminTokens.orange),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'با تأیید، اشتراک جاری مرکز روی این پلن ثبت می‌شود و ماژول‌های مرکز همگام می‌گردند.',
              style: adminCellStyle(),
            ),
          ],
        ),
      ),
      actions: [
        Builder(
          builder: (dialogContext) => KitSecondaryButton(
            label: 'انصراف',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        ),
        const SizedBox(width: 10),
        Builder(
          builder: (dialogContext) => KitPrimaryButton(
            label: CenterPlansStrings.assignSubscription,
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(centerPlansRepositoryProvider).createSubscription(
            centerId: scope.$1,
            regionId: scope.$2,
            body: {'plan': plan.id, 'status': 'active'},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اشتراک روی پلن ثبت شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت اشتراک ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageCenterPlansProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت پلن مرکز را ندارید.')),
      );
    }

    final activePlans = _rows.where((r) => r.isActive).length;
    final currentName =
        _subs.isEmpty ? '—' : (_subs.first.planName ?? 'پلن فعال');

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'پلن‌های کاتالوگ',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پلن فعال',
          value: CommerceFormat.qty(activePlans),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'اشتراک جاری',
          value: currentName,
          icon: Icons.card_membership_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('active', CenterPlansStrings.statusActive),
                ('inactive', CenterPlansStrings.statusInactive),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی نام پلن یا ماژول…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _statusFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
          AdminButton(
            label: CenterPlansStrings.createPlan,
            icon: Icons.add_rounded,
            onPressed: () => _openCreateOrEdit(),
          ),
        ],
      ),
      child: _cards(),
    );
  }

  Widget _cards() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? CenterPlansStrings.emptyPlansSubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        final mid = constraints.maxWidth >= 640;
        final cross = wide ? 3 : (mid ? 2 : 1);
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: rows.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cross,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 220,
          ),
          itemBuilder: (context, i) {
            final plan = rows[i];
            return _PlanCard(
              plan: plan,
              groupSummary: _groupSummary(plan),
              quotas: _quotaChips(plan),
              onEdit: () => _openCreateOrEdit(plan: plan),
              onDuplicate: () =>
                  _openCreateOrEdit(plan: plan, duplicate: true),
              onDeactivate: () => _deactivate(plan),
              onAssign: plan.isActive
                  ? () => _openChangeRequest(plan)
                  : null,
            );
          },
        );
      },
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: AdminText.ts(11.5, FontWeight.w700, tone),
      ),
    );
  }
}

class _PlanCard extends StatefulWidget {
  const _PlanCard({
    required this.plan,
    required this.groupSummary,
    required this.quotas,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDeactivate,
    this.onAssign,
  });

  final CenterPlanData plan;
  final String groupSummary;
  final List<String> quotas;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDeactivate;
  final VoidCallback? onAssign;

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AdminTokens.animMed,
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
          border: Border.all(
            color: _hover
                ? context.primary.withValues(alpha: 0.35)
                : context.outlineVariant.withValues(alpha: 0.75),
          ),
          boxShadow: _hover
              ? AdminTokens.liftShadow(context, context.primary)
              : AdminTokens.softShadow(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          15,
                          FontWeight.w800,
                          context.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 14,
                            color: AdminTokens.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${CommerceFormat.qty(plan.durationDays)} روز',
                            style: AdminText.ts(
                              12.5,
                              FontWeight.w600,
                              AdminTokens.muted,
                            ),
                          ),
                          const SizedBox(width: 10),
                          _PlanStatusPill(status: plan.status),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'عملیات پلن',
                  onSelected: (v) {
                    switch (v) {
                      case 'edit':
                        widget.onEdit();
                      case 'duplicate':
                        widget.onDuplicate();
                      case 'assign':
                        widget.onAssign?.call();
                      case 'deactivate':
                        widget.onDeactivate();
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('ویرایش'),
                    ),
                    const PopupMenuItem(
                      value: 'duplicate',
                      child: Text('کپی / تکرار'),
                    ),
                    if (widget.onAssign != null)
                      const PopupMenuItem(
                        value: 'assign',
                        child: Text('اعمال روی مرکز'),
                      ),
                    if (plan.isActive)
                      const PopupMenuItem(
                        value: 'deactivate',
                        child: Text('غیرفعال‌سازی'),
                      ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.more_vert_rounded, size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              widget.groupSummary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                12.5,
                FontWeight.w600,
                context.onSurface.withValues(alpha: 0.78),
              ),
            ),
            const Spacer(),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final q in widget.quotas.take(4))
                  _MetaChip(label: q, tone: AdminTokens.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
