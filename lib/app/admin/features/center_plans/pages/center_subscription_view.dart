import 'package:center_plans/center_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules.dart';

String _subJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.date(dt.toLocal());
}

int? _remainingDays(CenterSubscriptionData row) {
  final end = DateTime.tryParse(row.endsAt ?? '');
  if (end == null) return null;
  final diff = end.toLocal().difference(DateTime.now()).inDays;
  return diff;
}

double _periodProgress(CenterSubscriptionData row) {
  final start = DateTime.tryParse(row.startsAt);
  final end = DateTime.tryParse(row.endsAt ?? '');
  if (start == null || end == null) return 0;
  final total = end.difference(start).inSeconds;
  if (total <= 0) return 1;
  final used = DateTime.now().difference(start).inSeconds;
  return (used / total).clamp(0.0, 1.0);
}

(Color, Color) _subStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'trial':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'expired':
      return (AdminTokens.border, AdminTokens.muted);
    case 'cancelled':
      return (AdminTokens.redPale, AdminTokens.red);
    case 'suspended':
      return (AdminTokens.orangePale, AdminTokens.orange);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class _SubStatusPill extends StatelessWidget {
  const _SubStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _subStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        CenterPlansStrings.subscriptionStatusLabel(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class CenterSubscriptionView extends ConsumerStatefulWidget {
  const CenterSubscriptionView({super.key});

  @override
  ConsumerState<CenterSubscriptionView> createState() =>
      _CenterSubscriptionViewState();
}

class _CenterSubscriptionViewState
    extends ConsumerState<CenterSubscriptionView> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<CenterPlanData> _plans = const [];
  List<CenterPlanData> _allPlans = const [];
  List<CenterSubscriptionData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
      final plans = await repo.listPlans(
        centerId: scope.$1,
        regionId: scope.$2,
      );
      final rows = await repo.listSubscriptions(
        centerId: scope.$1,
        regionId: scope.$2,
        currentOnly: true,
      );
      if (!mounted) return;
      setState(() {
        _allPlans = plans;
        _plans = plans.where((p) => p.isActive).toList();
        _rows = rows;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت اشتراک مرکز';
      });
    }
  }

  CenterPlanData? _planFor(CenterSubscriptionData row) {
    for (final p in _allPlans) {
      if (p.id == row.planId) return p;
    }
    return null;
  }

  Future<void> _openAssign({CenterSubscriptionData? current}) async {
    final formKey = GlobalKey<_AssignSubscriptionBodyState>();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: current == null
          ? CenterPlansStrings.assignSubscription
          : 'تغییر پلن اشتراک',
      subtitle: 'پلن نرم‌افزاری مرکز را انتخاب کنید',
      icon: Icons.card_membership_outlined,
      width: 620,
      height: 520,
      body: _AssignSubscriptionBody(
        key: formKey,
        plans: _plans,
        busy: busy,
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: current == null ? 'ثبت اشتراک' : 'اعمال تغییر',
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    busy.dispose();
    if (ok == true) await _load(soft: true);
  }

  Future<void> _cancel(CenterSubscriptionData row) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'لغو اشتراک',
      subtitle: row.planName ?? 'اشتراک جاری',
      icon: Icons.cancel_outlined,
      width: 460,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          'اشتراک لغو می‌شود و همگام‌سازی ماژول‌های مرکز انجام می‌گردد.',
          style: adminCellStyle(),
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
            label: 'لغو اشتراک',
            icon: Icons.check_rounded,
            background: const Color(0xFFDC2626),
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(centerPlansRepositoryProvider).cancelSubscription(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اشتراک لغو شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'لغو اشتراک ناموفق بود');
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

    final live = _rows.where((r) => r.isLive).length;
    final modules = _rows.expand((r) => r.planModuleNames).toSet().length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'اشتراک زنده',
          value: CommerceFormat.qty(live),
          icon: Icons.card_membership_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پلن‌های قابل انتخاب',
          value: CommerceFormat.qty(_plans.length),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'ماژول فعال',
          value: CommerceFormat.qty(modules),
          icon: Icons.extension_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'وضعیت مرکز',
          value: live > 0 ? 'فعال' : 'بدون اشتراک',
          icon: Icons.apartment_outlined,
          tone: live > 0 ? KpiTone.teal : KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          Expanded(
            child: Text(
              'وضعیت اشتراک جاری مرکز، مانده روز و سقف‌های پلن',
              style: adminCellStyle(),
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
            label: CenterPlansStrings.assignSubscription,
            icon: Icons.add_rounded,
            onPressed: _plans.isEmpty ? null : () => _openAssign(),
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => _load(soft: true),
          ),
        ],
      ),
      child: _content(),
    );
  }

  Widget _content() {
    if (_rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              CenterPlansStrings.emptySubscriptionSubtitle,
              style: adminCellStyle(),
            ),
            const SizedBox(height: 16),
            AdminButton(
              label: CenterPlansStrings.assignSubscription,
              icon: Icons.add_rounded,
              onPressed: _plans.isEmpty ? null : () => _openAssign(),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        for (final row in _rows) ...[
          _CurrentSubscriptionCard(
            row: row,
            plan: _planFor(row),
            onChange: row.isLive ? () => _openAssign(current: row) : null,
            onCancel: row.isLive ? () => _cancel(row) : null,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _CurrentSubscriptionCard extends StatelessWidget {
  const _CurrentSubscriptionCard({
    required this.row,
    required this.plan,
    this.onChange,
    this.onCancel,
  });

  final CenterSubscriptionData row;
  final CenterPlanData? plan;
  final VoidCallback? onChange;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final remaining = _remainingDays(row);
    final progress = _periodProgress(row);
    final groups = centerPlanGroupsFor(row.planModuleNames);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.75),
        ),
        boxShadow: AdminTokens.softShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.planName ?? 'پلن مرکز',
                      style: AdminText.ts(
                        17,
                        FontWeight.w800,
                        context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _SubStatusPill(status: row.status),
                        const SizedBox(width: 10),
                        Text(
                          '${_subJalali(row.startsAt)} تا ${_subJalali(row.endsAt)}',
                          style: AdminText.ts(
                            12.5,
                            FontWeight.w600,
                            AdminTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onChange != null)
                AdminButton(
                  label: 'تغییر پلن',
                  icon: Icons.swap_horiz_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: onChange,
                ),
              if (onCancel != null) ...[
                const SizedBox(width: 8),
                AdminButton(
                  label: 'لغو',
                  icon: Icons.cancel_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: onCancel,
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          _RemainingDaysBar(
            remaining: remaining,
            progress: progress,
          ),
          const SizedBox(height: 18),
          Text(
            'سقف‌های پلن',
            style: AdminText.ts(13, FontWeight.w800, context.onSurface),
          ),
          const SizedBox(height: 10),
          _QuotaBars(plan: plan),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'گروه‌های ماژول فعال',
              style: AdminText.ts(13, FontWeight.w800, context.onSurface),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in groups)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTokens.bluePale,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${g.titleFa} · ${CommerceFormat.qty(g.modules.where((m) => row.planModuleNames.contains(m.code)).length)}',
                      style: AdminText.ts(
                        12,
                        FontWeight.w700,
                        AdminTokens.blue,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RemainingDaysBar extends StatelessWidget {
  const _RemainingDaysBar({
    required this.remaining,
    required this.progress,
  });

  final int? remaining;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final label = remaining == null
        ? 'بدون تاریخ پایان'
        : (remaining! < 0
            ? 'منقضی شده'
            : '${CommerceFormat.qty(remaining!)} روز مانده');
    final tone = remaining == null
        ? AdminTokens.blue
        : (remaining! < 0
            ? AdminTokens.red
            : (remaining! <= 14 ? AdminTokens.orange : AdminTokens.green));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'دوره اشتراک',
              style: AdminText.ts(13, FontWeight.w800, context.onSurface),
            ),
            const Spacer(),
            Text(
              label,
              style: AdminText.ts(12.5, FontWeight.w700, tone),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: remaining == null ? null : progress,
            minHeight: 10,
            backgroundColor: tone.withValues(alpha: 0.12),
            color: tone,
          ),
        ),
      ],
    );
  }
}

class _QuotaBars extends StatelessWidget {
  const _QuotaBars({required this.plan});

  final CenterPlanData? plan;

  @override
  Widget build(BuildContext context) {
    final items = <(String, int?, String)>[
      ('مشاوران', plan?.maxCounselors, 'نفر'),
      ('شعب', plan?.maxBranches, 'شعبه'),
      ('جلسات ماهانه', plan?.monthlySessionQuota, 'جلسه'),
      ('فضای اسناد', plan?.documentStorageQuotaMb, 'مگابایت'),
    ];

    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _QuotaBarRow(
              label: item.$1,
              limit: item.$2,
              unit: item.$3,
            ),
          ),
      ],
    );
  }
}

class _QuotaBarRow extends StatelessWidget {
  const _QuotaBarRow({
    required this.label,
    required this.limit,
    required this.unit,
  });

  final String label;
  final int? limit;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final unlimited = limit == null;
    final tone = unlimited ? AdminTokens.blue : AdminTokens.purple;
    final valueLabel =
        unlimited ? 'نامحدود' : 'سقف ${CommerceFormat.qty(limit!)} $unit';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AdminText.ts(12.5, FontWeight.w700, context.onSurface),
            ),
            const Spacer(),
            Text(
              valueLabel,
              style: AdminText.ts(12, FontWeight.w700, tone),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            // Capacity meter (live usage not exposed on CenterPlan API).
            value: unlimited ? null : 0.22,
            minHeight: 8,
            backgroundColor: tone.withValues(alpha: 0.12),
            color: tone.withValues(alpha: unlimited ? 0.4 : 0.7),
          ),
        ),
      ],
    );
  }
}

class _AssignSubscriptionBody extends ConsumerStatefulWidget {
  const _AssignSubscriptionBody({
    super.key,
    required this.plans,
    required this.busy,
  });

  final List<CenterPlanData> plans;
  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_AssignSubscriptionBody> createState() =>
      _AssignSubscriptionBodyState();
}

class _AssignSubscriptionBodyState
    extends ConsumerState<_AssignSubscriptionBody> {
  List<TaxonomyOption> _plan = const [];
  String? _error;

  void submit() => _submit();

  List<TaxonomyOption> get _planOpts => [
        for (final p in widget.plans)
          TaxonomyOption(
            value: p.id,
            label: '${p.name} · ${CommerceFormat.qty(p.durationDays)} روز',
          ),
      ];

  Future<void> _submit() async {
    if (widget.busy.value) return;
    final planId = _plan.isEmpty ? null : int.tryParse('${_plan.first.value}');
    if (planId == null) {
      setState(() => _error = 'انتخاب پلن لازم است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(centerPlansRepositoryProvider).createSubscription(
            centerId: center.centerId,
            regionId: center.regionId,
            body: {'plan': planId, 'status': 'active'},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اشتراک ثبت شد');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = 'ثبت اشتراک ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminOptionPicker(
            label: 'پلن نرم‌افزاری',
            hint: 'جستجو و انتخاب پلن',
            searchHint: 'نام پلن…',
            multiple: false,
            required: true,
            icon: Icons.workspace_premium_outlined,
            staticOptions: _planOpts,
            selected: _plan,
            onChanged: (v) => setState(() => _plan = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
          ],
        ],
      ),
    );
  }
}
