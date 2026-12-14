import 'package:care_plans/care_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/care_plan/care_plan_providers.dart';

class CarePlanTab extends ConsumerWidget {
  const CarePlanTab({
    super.key,
    required this.caseId,
    required this.caseLabel,
  });

  final int caseId;
  final String caseLabel;

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    CarePlan? existing,
  }) async {
    List<ProviderSummary> providers = const [];
    List<ServiceData> services = const [];
    List<CareGoal> goals = const [];
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      providers = await ref.read(profilesRepositoryProvider).listProviders(
            centerId: centerId,
            regionId: regionId,
          );
      services = await ref.read(serviceCatalogRepositoryProvider).listServices(
            centerId: centerId,
            regionId: regionId,
          );
      if (existing != null) {
        goals = await ref.read(carePlansRepositoryProvider).listGoals(
              centerId: centerId,
              regionId: regionId,
              planId: existing.id,
            );
      }
    } catch (_) {}
    if (!context.mounted) return;
    final saved = await showAdminDialog<bool>(
      context,
      title: existing == null
          ? CarePlansStrings.createPlan
          : CarePlansStrings.editPlan,
      subtitle: existing == null
          ? 'برنامه برای $caseLabel'
          : existing.title,
      icon: Icons.assignment_outlined,
      width: 640,
      height: 720,
      body: _PlanEditorBody(
        caseId: caseId,
        existing: existing,
        providers: providers,
        services: services,
        initialGoals: goals,
      ),
    );
    if (saved == true) {
      ref.invalidate(caseCarePlansProvider);
    }
  }

  Future<void> _goalProgress(
    BuildContext context,
    WidgetRef ref,
    CarePlan plan,
  ) async {
    List<CareGoal> goals = const [];
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      goals = await ref.read(carePlansRepositoryProvider).listGoals(
            centerId: centerId,
            regionId: regionId,
            planId: plan.id,
          );
    } catch (_) {}
    if (!context.mounted) return;
    if (goals.isEmpty) {
      ToastService().showError(context, CarePlansStrings.emptyGoals);
      return;
    }
    final saved = await showAdminDialog<bool>(
      context,
      title: CarePlansStrings.goalProgress,
      subtitle: plan.title,
      icon: Icons.trending_up_rounded,
      width: 520,
      height: 480,
      body: _GoalProgressBody(planId: plan.id, goals: goals),
    );
    if (saved == true) {
      ref.invalidate(caseCarePlansProvider);
    }
  }

  Future<void> _closePlan(
    BuildContext context,
    WidgetRef ref,
    CarePlan plan,
  ) async {
    final noteCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: CarePlansStrings.closePlan,
      subtitle: plan.title,
      icon: Icons.lock_outline,
      width: 480,
      height: 360,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'با بستن برنامه، وضعیت به «تکمیل‌شده» تغییر می‌کند.',
              style: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
            ),
            const SizedBox(height: 14),
            KitTextField(
              controller: noteCtrl,
              label: 'یادداشت بستن (اختیاری)',
              icon: Icons.notes_outlined,
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: CarePlansStrings.closePlan,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    busy.dispose();
    if (ok != true || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(carePlansRepositoryProvider).closePlan(
            centerId: centerId,
            regionId: regionId,
            planId: plan.id,
            note: note,
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'برنامه بسته شد');
      ref.invalidate(caseCarePlansProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'بستن برنامه ناموفق بود');
    }
  }

  Future<void> _scheduleSessions(
    BuildContext context,
    WidgetRef ref,
    CarePlan plan,
  ) async {
    final busy = ValueNotifier(false);
    try {
      busy.value = true;
      final (centerId, regionId) = caseWorkspaceScope(context);
      final updated = await ref.read(carePlansRepositoryProvider).scheduleSessions(
            centerId: centerId,
            regionId: regionId,
            planId: plan.id,
          );
      if (!context.mounted) return;
      final status = CarePlansStrings.planningRequestStatusLabel(
        updated.planningRequestStatus.isEmpty
            ? 'open'
            : updated.planningRequestStatus,
      );
      ToastService().showSuccess(
        context,
        'درخواست چیدن جلسات ثبت شد · $status',
      );
      ref.invalidate(caseCarePlansProvider);
      await showAdminDialog<void>(
        context,
        title: CarePlansStrings.scheduleSessions,
        subtitle: plan.title,
        icon: Icons.event_available_outlined,
        width: 440,
        height: 280,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'وضعیت درخواست: $status',
              style: AdminText.ts(14, FontWeight.w700, AdminTokens.ink),
            ),
            const SizedBox(height: 8),
            Text(
              'جلسات باقی‌مانده: ${updated.remainingSessions}',
              style: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
            ),
            if (updated.planningRequestId != null) ...[
              const SizedBox(height: 6),
              Text(
                'شناسه درخواست: #${updated.planningRequestId}',
                style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
              ),
            ],
          ],
        ),
        actions: [
          KitSecondaryButton(
            label: 'بستن',
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      );
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(
        context,
        'چیدن جلسات ناموفق بود. خدمت و جلسات باقی‌مانده را بررسی کنید.',
      );
    } finally {
      busy.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canViewCarePlansProvider)) {
      return tabEmpty(
        icon: Icons.lock_outline,
        title: 'دسترسی ندارید',
        subtitle: 'مجوز مشاهده برنامه درمان برای حساب شما فعال نیست.',
      );
    }
    final canManage = ref.watch(canManageCarePlansProvider);
    final key = caseWorkspaceKey(context, caseId: caseId);
    final async = ref.watch(caseCarePlansProvider(key));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => tabEmpty(
        icon: Icons.medical_services_outlined,
        title: 'بارگذاری برنامه‌ها ناموفق بود',
        subtitle: 'دوباره این زبانه را باز کنید.',
      ),
      data: (plans) => sectionShell(
        context,
        title: 'برنامه‌های درمان',
        subtitle: 'اهداف، جلسات و چیدن نوبت‌های باقی‌مانده',
        trailing: gatedActionButton(
          allowed: canManage,
          label: CarePlansStrings.createPlan,
          icon: Icons.add_rounded,
          onPressed: () => _openEditor(context, ref),
        ),
        child: plans.isEmpty
            ? Text(
                CarePlansStrings.emptyPlans,
                style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
              )
            : Column(
                children: [
                  for (final plan in plans)
                    _PlanCard(
                      plan: plan,
                      canManage: canManage,
                      onEdit: () => _openEditor(context, ref, existing: plan),
                      onProgress: () => _goalProgress(context, ref, plan),
                      onClose: () => _closePlan(context, ref, plan),
                      onSchedule: () => _scheduleSessions(context, ref, plan),
                    ),
                ],
              ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.canManage,
    required this.onEdit,
    required this.onProgress,
    required this.onClose,
    required this.onSchedule,
  });

  final CarePlan plan;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onProgress;
  final VoidCallback onClose;
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final counselor =
        plan.counselorName.trim().isEmpty ? '—' : plan.counselorName.trim();
    final reqStatus = plan.planningRequestStatus.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AdminTokens.greenPale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AdminTokens.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'مشاور: $counselor · '
                      '${CarePlansStrings.planStatusLabel(plan.status)} · '
                      '${CarePlansStrings.fieldProgress}: ${plan.progressLabel}',
                      style: AdminText.ts(
                        12,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                    if (reqStatus.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'چیدن جلسات: '
                        '${CarePlansStrings.planningRequestStatusLabel(reqStatus)}',
                        style: AdminText.ts(
                          11.5,
                          FontWeight.w600,
                          AdminTokens.blue,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (canManage) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _miniAction(
                  label: CarePlansStrings.editPlan,
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                _miniAction(
                  label: CarePlansStrings.goalProgress,
                  icon: Icons.trending_up_rounded,
                  onPressed: onProgress,
                ),
                if (!plan.isClosed)
                  _miniAction(
                    label: CarePlansStrings.scheduleSessions,
                    icon: Icons.event_available_outlined,
                    onPressed: onSchedule,
                  ),
                if (!plan.isClosed)
                  _miniAction(
                    label: CarePlansStrings.closePlan,
                    icon: Icons.lock_outline,
                    onPressed: onClose,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniAction({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, style: AdminText.ts(12, FontWeight.w700, AdminTokens.ink)),
      style: TextButton.styleFrom(
        foregroundColor: AdminTokens.ink,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _PlanEditorBody extends ConsumerStatefulWidget {
  const _PlanEditorBody({
    required this.caseId,
    required this.existing,
    required this.providers,
    required this.services,
    required this.initialGoals,
  });

  final int caseId;
  final CarePlan? existing;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final List<CareGoal> initialGoals;

  @override
  ConsumerState<_PlanEditorBody> createState() => _PlanEditorBodyState();
}

class _PlanEditorBodyState extends ConsumerState<_PlanEditorBody> {
  final _busy = ValueNotifier(false);
  late final TextEditingController _titleCtrl;
  late final TextEditingController _techniquesCtrl;
  late final TextEditingController _plannedCtrl;
  late final TextEditingController _startCtrl;
  late final TextEditingController _reviewCtrl;
  late final List<TextEditingController> _goalCtrls;
  List<TaxonomyOption> _provider = const [];
  List<TaxonomyOption> _service = const [];
  List<TaxonomyOption> _frequency = const [];
  String? _error;

  static const _freqOpts = <(String, String)>[
    ('weekly', 'هفتگی'),
    ('biweekly', 'دوهفته‌ای'),
    ('monthly', 'ماهانه'),
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _techniquesCtrl = TextEditingController(text: p?.techniques ?? '');
    _plannedCtrl = TextEditingController(
      text: p == null || p.plannedSessions <= 0 ? '' : '${p.plannedSessions}',
    );
    _startCtrl = TextEditingController(text: p?.periodStart ?? '');
    _reviewCtrl = TextEditingController(text: p?.periodEnd ?? '');
    _goalCtrls = [
      for (final g in widget.initialGoals)
        TextEditingController(text: g.title),
      if (widget.initialGoals.isEmpty) TextEditingController(),
    ];
    if (p?.preferredProviderId != null) {
      final match = widget.providers.where((x) => x.id == p!.preferredProviderId);
      if (match.isNotEmpty) {
        final row = match.first;
        _provider = [
          TaxonomyOption(
            value: row.id,
            label: row.fullName.isEmpty ? 'مشاور' : row.fullName,
          ),
        ];
      }
    }
    if (p?.serviceId != null) {
      final match = widget.services.where((x) => x.id == p!.serviceId);
      if (match.isNotEmpty) {
        final row = match.first;
        _service = [TaxonomyOption(value: row.id, label: row.name)];
      }
    }
    if (p != null && p.frequency.isNotEmpty) {
      final label = CarePlansStrings.frequencyLabel(p.frequency);
      _frequency = [TaxonomyOption(value: p.frequency, label: label)];
    }
  }

  @override
  void dispose() {
    _busy.dispose();
    _titleCtrl.dispose();
    _techniquesCtrl.dispose();
    _plannedCtrl.dispose();
    _startCtrl.dispose();
    _reviewCtrl.dispose();
    for (final c in _goalCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  List<TaxonomyOption> get _serviceOpts => [
        for (final s in widget.services)
          TaxonomyOption(value: s.id, label: s.name),
      ];

  List<TaxonomyOption> get _freqStatic => [
        for (final e in _freqOpts) TaxonomyOption(value: e.$1, label: e.$2),
      ];

  Future<void> _pickDate(TextEditingController ctrl) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: DateTime.tryParse(ctrl.text.trim()) ?? DateTime.now(),
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    final y = picked.year.toString().padLeft(4, '0');
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    setState(() => ctrl.text = '$y-$m-$d');
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'عنوان برنامه الزامی است');
      return;
    }
    final planned = int.tryParse(_plannedCtrl.text.trim()) ?? 0;
    final providerId =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    final serviceId =
        _service.isEmpty ? null : int.tryParse('${_service.first.value}');
    final frequency =
        _frequency.isEmpty ? '' : '${_frequency.first.value}';
    final goals = [
      for (final c in _goalCtrls)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    ];
    _busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final repo = ref.read(carePlansRepositoryProvider);
      if (widget.existing == null) {
        await repo.createPlan(
          centerId: centerId,
          regionId: regionId,
          caseId: widget.caseId,
          title: title,
          periodStart:
              _startCtrl.text.trim().isEmpty ? null : _startCtrl.text.trim(),
          periodEnd: _reviewCtrl.text.trim().isEmpty
              ? null
              : _reviewCtrl.text.trim(),
          techniques: _techniquesCtrl.text.trim(),
          frequency: frequency,
          plannedSessions: planned,
          serviceId: serviceId,
          preferredProviderId: providerId,
          goals: goals,
        );
      } else {
        await repo.updatePlan(
          centerId: centerId,
          regionId: regionId,
          planId: widget.existing!.id,
          title: title,
          periodStart:
              _startCtrl.text.trim().isEmpty ? null : _startCtrl.text.trim(),
          periodEnd: _reviewCtrl.text.trim().isEmpty
              ? null
              : _reviewCtrl.text.trim(),
          techniques: _techniquesCtrl.text.trim(),
          frequency: frequency,
          plannedSessions: planned,
          serviceId: serviceId,
          preferredProviderId: providerId,
        );
        // Append newly typed goals that weren't in the initial list.
        final existingTitles = {
          for (final g in widget.initialGoals) g.title.trim(),
        };
        for (final g in goals) {
          if (existingTitles.contains(g)) continue;
          await repo.createGoal(
            centerId: centerId,
            regionId: regionId,
            planId: widget.existing!.id,
            title: g,
            description: '',
          );
        }
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        widget.existing == null ? 'برنامه ایجاد شد' : 'برنامه به‌روز شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'ذخیره برنامه ناموفق بود');
    }
  }

  Widget _dateTile(String label, TextEditingController ctrl) {
    final raw = ctrl.text.trim();
    final shown = raw.isEmpty ? 'انتخاب تاریخ' : formBuilderJalaliDate(raw);
    return InkWell(
      onTap: () => _pickDate(ctrl),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_month_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
          shown,
          style: AdminText.ts(
            13.5,
            FontWeight.w600,
            raw.isEmpty ? AdminTokens.muted : AdminTokens.ink,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: _titleCtrl,
                  label: CarePlansStrings.fieldTitle,
                  icon: Icons.title_outlined,
                  required: true,
                ),
                const SizedBox(height: 12),
                AdminOptionPicker(
                  label: CarePlansStrings.fieldCounselor,
                  hint: 'انتخاب مشاور',
                  searchHint: 'نام مشاور…',
                  multiple: false,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 12),
                AdminOptionPicker(
                  label: CarePlansStrings.fieldService,
                  hint: 'خدمت برای چیدن جلسات',
                  searchHint: 'نام خدمت…',
                  multiple: false,
                  icon: Icons.medical_services_outlined,
                  staticOptions: _serviceOpts,
                  selected: _service,
                  onChanged: (v) => setState(() => _service = v),
                ),
                const SizedBox(height: 12),
                Text(
                  CarePlansStrings.fieldGoals,
                  style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _goalCtrls.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: KitTextField(
                            controller: _goalCtrls[i],
                            label: 'هدف ${i + 1}',
                            icon: Icons.flag_outlined,
                          ),
                        ),
                        if (_goalCtrls.length > 1)
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _goalCtrls.removeAt(i).dispose();
                              });
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() => _goalCtrls.add(TextEditingController()));
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(CarePlansStrings.addGoal),
                  ),
                ),
                const SizedBox(height: 8),
                KitTextField(
                  controller: _techniquesCtrl,
                  label: CarePlansStrings.fieldTechniques,
                  icon: Icons.psychology_outlined,
                  maxLines: 3,
                  hint: 'هر تکنیک در یک خط',
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: _plannedCtrl,
                  label: CarePlansStrings.fieldPlannedSessions,
                  icon: Icons.numbers_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                AdminOptionPicker(
                  label: CarePlansStrings.fieldFrequency,
                  hint: 'تناوب جلسات',
                  searchHint: 'تناوب…',
                  multiple: false,
                  icon: Icons.repeat_rounded,
                  staticOptions: _freqStatic,
                  selected: _frequency,
                  onChanged: (v) => setState(() => _frequency = v),
                ),
                const SizedBox(height: 12),
                _dateTile(CarePlansStrings.fieldStartDate, _startCtrl),
                const SizedBox(height: 12),
                _dateTile(CarePlansStrings.fieldReviewDate, _reviewCtrl),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const Spacer(),
            AdminPrimaryButton(
              busy: _busy,
              label: CarePlansStrings.save,
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}

class _GoalProgressBody extends ConsumerStatefulWidget {
  const _GoalProgressBody({required this.planId, required this.goals});

  final int planId;
  final List<CareGoal> goals;

  @override
  ConsumerState<_GoalProgressBody> createState() => _GoalProgressBodyState();
}

class _GoalProgressBodyState extends ConsumerState<_GoalProgressBody> {
  final _busy = ValueNotifier(false);
  late List<TaxonomyOption> _selected;
  late final TextEditingController _progressCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    final first = widget.goals.first;
    _selected = [
      TaxonomyOption(
        value: first.id,
        label: '${first.title} (${first.progress}٪)',
      ),
    ];
    _progressCtrl = TextEditingController(text: '${first.progress}');
  }

  @override
  void dispose() {
    _busy.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _opts => [
        for (final g in widget.goals)
          TaxonomyOption(
            value: g.id,
            label: '${g.title} (${g.progress}٪)',
          ),
      ];

  Future<void> _submit() async {
    if (_busy.value) return;
    final goalId =
        _selected.isEmpty ? null : int.tryParse('${_selected.first.value}');
    final progress = int.tryParse(_progressCtrl.text.trim());
    if (goalId == null || progress == null || progress < 0 || progress > 100) {
      setState(() => _error = 'هدف و پیشرفت ۰ تا ۱۰۰ لازم است');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(carePlansRepositoryProvider).updateGoal(
            centerId: centerId,
            regionId: regionId,
            planId: widget.planId,
            goalId: goalId,
            progress: progress,
            status: progress >= 100 ? 'achieved' : 'active',
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پیشرفت هدف ثبت شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'ثبت پیشرفت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'هدف',
                  hint: 'انتخاب هدف',
                  searchHint: 'هدف…',
                  multiple: false,
                  required: true,
                  icon: Icons.flag_outlined,
                  staticOptions: _opts,
                  selected: _selected,
                  onChanged: (v) {
                    setState(() {
                      _selected = v;
                      if (v.isNotEmpty) {
                        final id = int.tryParse('${v.first.value}');
                        CareGoal? match;
                        for (final g in widget.goals) {
                          if (g.id == id) {
                            match = g;
                            break;
                          }
                        }
                        if (match != null) {
                          _progressCtrl.text = '${match.progress}';
                        }
                      }
                    });
                  },
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _progressCtrl,
                  label: 'پیشرفت (۰ تا ۱۰۰)',
                  icon: Icons.percent_rounded,
                  keyboardType: TextInputType.number,
                  required: true,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const Spacer(),
            AdminPrimaryButton(
              busy: _busy,
              label: 'ثبت',
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
