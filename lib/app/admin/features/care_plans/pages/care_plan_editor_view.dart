// Admin · care plan editor — KPI + case picker + modal create (no raw case id).

import 'package:care_plans/care_plans.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class CarePlanEditorView extends ConsumerStatefulWidget {
  const CarePlanEditorView({super.key, this.planId});

  final int? planId;

  @override
  ConsumerState<CarePlanEditorView> createState() => _CarePlanEditorViewState();
}

class _CarePlanEditorViewState extends ConsumerState<CarePlanEditorView> {
  bool _loading = true;
  String? _error;
  List<CarePlan> _plans = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  CarePlan? _selected;
  List<CareGoal> _goals = const [];
  List<CareHomework> _homework = const [];
  String _search = '';
  final _searchCtrl = TextEditingController();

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

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) return c.fullName;
    }
    return 'مراجع';
  }

  String _caseLabel(int caseId) {
    for (final c in _cases) {
      if (c.id == caseId) {
        return '${c.code} · ${_clientName(c.primaryClientId)}';
      }
    }
    return 'پرونده';
  }

  List<TaxonomyOption> get _caseOptions => [
        for (final c in _cases)
          TaxonomyOption(
            value: c.id,
            label: '${c.code} · ${_clientName(c.primaryClientId)}',
          ),
      ];

  Future<void> _load() async {
    if (!ref.read(canViewCarePlansProvider)) {
      setState(() {
        _loading = false;
        _plans = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final repo = ref.read(carePlansRepositoryProvider);
      final plans = await repo.listPlans(
        centerId: centerId,
        regionId: regionId,
      );
      var cases = <ClinicalCaseData>[];
      try {
        if (ref.read(canViewClinicalCasesProvider)) {
          cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        cases = const [];
      }
      var clients = <ClientSummary>[];
      try {
        if (ref.read(canViewClientsProvider)) {
          clients = await ref.read(profilesRepositoryProvider).listClients(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        clients = const [];
      }

      CarePlan? active;
      if (widget.planId != null && widget.planId! > 0) {
        active = plans.cast<CarePlan?>().firstWhere(
              (item) => item?.id == widget.planId,
              orElse: () => null,
            );
      }
      active ??= plans.isNotEmpty ? plans.first : null;
      List<CareGoal> goals = const [];
      List<CareHomework> hw = const [];
      if (active != null) {
        goals = await repo.listGoals(
          centerId: centerId,
          regionId: regionId,
          planId: active.id,
        );
        hw = await repo.listPlanHomework(
          centerId: centerId,
          regionId: regionId,
          planId: active.id,
        );
      }
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _cases = cases;
        _clients = clients;
        _selected = active;
        _goals = goals;
        _homework = hw;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت برنامه‌های مراقبت';
      });
    }
  }

  Future<void> _selectPlan(CarePlan plan) async {
    setState(() {
      _selected = plan;
      _loading = true;
    });
    try {
      final (centerId, regionId) = _scope();
      final repo = ref.read(carePlansRepositoryProvider);
      final goals = await repo.listGoals(
        centerId: centerId,
        regionId: regionId,
        planId: plan.id,
      );
      final hw = await repo.listPlanHomework(
        centerId: centerId,
        regionId: regionId,
        planId: plan.id,
      );
      if (!mounted) return;
      setState(() {
        _goals = goals;
        _homework = hw;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در بارگذاری جزئیات برنامه';
      });
    }
  }

  Future<void> _createPlanDialog() async {
    final titleCtrl = TextEditingController();
    final periodCtrl = TextEditingController();
    var pickedCase = <TaxonomyOption>[];

    final ok = await showAdminDialog<bool>(
      context,
      title: CarePlansStrings.createPlan,
      subtitle: 'پرونده و عنوان برنامه مراقبت را مشخص کنید',
      icon: Icons.assignment_outlined,
      width: 560,
      height: 460,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_caseOptions.isEmpty)
                  Text(
                    'پرونده‌ای برای انتخاب نیست. ابتدا پرونده بالینی باز کنید.',
                    style: adminSoftCellStyle(),
                  )
                else
                  AdminOptionPicker(
                    label: 'پرونده / مراجع',
                    hint: 'جستجو و انتخاب پرونده',
                    searchHint: 'کد پرونده یا نام مراجع…',
                    multiple: false,
                    required: true,
                    icon: Icons.folder_open_outlined,
                    staticOptions: _caseOptions,
                    selected: pickedCase,
                    onChanged: (v) => setLocal(() => pickedCase = v),
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان برنامه'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: periodCtrl,
                  decoration: const InputDecoration(
                    labelText: 'دوره (اختیاری)',
                    hintText: 'مثلاً ۴ هفته اول',
                  ),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
          child: const Text('ایجاد'),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    final caseId =
        pickedCase.isEmpty ? null : int.tryParse('${pickedCase.first.value}');
    final title = titleCtrl.text.trim();
    if (caseId == null || title.isEmpty) {
      ToastService().showError(context, 'پرونده و عنوان برنامه الزامی است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(carePlansRepositoryProvider).createPlan(
            centerId: centerId,
            regionId: regionId,
            caseId: caseId,
            title: title,
            periodLabel: periodCtrl.text.trim(),
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'برنامه ایجاد شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ایجاد برنامه ناموفق بود');
    }
  }

  Future<void> _addGoalDialog() async {
    final plan = _selected;
    if (plan == null) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var clinical = true;

    final ok = await showAdminDialog<bool>(
      context,
      title: CarePlansStrings.addGoal,
      icon: Icons.flag_outlined,
      width: 520,
      height: 420,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'عنوان هدف'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'شرح هدف',
                  alignLabelWithHint: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(CarePlansStrings.clinicalPrivate),
                subtitle: const Text('اگر خاموش باشد برای مراجع قابل مشاهده است'),
                value: clinical,
                onChanged: (v) => setLocal(() => clinical = v),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
          child: const Text('ثبت هدف'),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    if (titleCtrl.text.trim().isEmpty) {
      ToastService().showError(context, 'عنوان هدف الزامی است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(carePlansRepositoryProvider).createGoal(
            centerId: centerId,
            regionId: regionId,
            planId: plan.id,
            title: titleCtrl.text.trim(),
            description: descCtrl.text.trim(),
            isClinical: clinical,
            visibleToClient: !clinical,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'هدف ثبت شد');
      await _selectPlan(plan);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت هدف ناموفق بود');
    }
  }

  Future<void> _addHomeworkDialog() async {
    final plan = _selected;
    if (plan == null) return;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    var visible = true;

    final ok = await showAdminDialog<bool>(
      context,
      title: CarePlansStrings.addHomework,
      icon: Icons.task_alt_outlined,
      width: 520,
      height: 420,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'عنوان تکلیف'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'متن تکلیف مناسب مراجع',
                  alignLabelWithHint: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(CarePlansStrings.visibleToClient),
                value: visible,
                onChanged: (v) => setLocal(() => visible = v),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
          child: const Text('ثبت تکلیف'),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    if (titleCtrl.text.trim().isEmpty) {
      ToastService().showError(context, 'عنوان تکلیف الزامی است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(carePlansRepositoryProvider).createHomework(
            centerId: centerId,
            regionId: regionId,
            planId: plan.id,
            title: titleCtrl.text.trim(),
            body: bodyCtrl.text.trim(),
            visibleToClient: visible,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تکلیف ثبت شد');
      await _selectPlan(plan);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت تکلیف ناموفق بود');
    }
  }

  List<CarePlan> get _filteredPlans {
    final q = _search.trim();
    if (q.isEmpty) return _plans;
    return _plans.where((p) {
      return p.title.contains(q) || _caseLabel(p.caseId).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewCarePlansProvider);
    final canManage = ref.watch(canManageCarePlansProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده برنامه مراقبت را ندارید.')),
      );
    }
    final plans = _filteredPlans;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _plans.isEmpty,
      emptyTitle: CarePlansStrings.emptyPlans,
      emptySubtitle: 'برنامه مراقبت جدیدی برای پرونده ایجاد کنید',
      filter: AdminFilterBar(
        children: [
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجو بر اساس عنوان برنامه یا مراجع…',
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (canManage)
            AdminButton(
              label: CarePlansStrings.createPlan,
              icon: Icons.add_rounded,
              onPressed: _createPlanDialog,
            ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: CarePlansStrings.planEditorTitle,
          value: CommerceFormat.qty(_plans.length),
          icon: Icons.assignment_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: CarePlansStrings.goalsSection,
          value: CommerceFormat.qty(_goals.length),
          icon: Icons.flag_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: CarePlansStrings.homeworkSection,
          value: CommerceFormat.qty(_homework.length),
          icon: Icons.task_alt_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (plans.isNotEmpty) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final plan in plans)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(
                          '${plan.title} · ${_caseLabel(plan.caseId)}',
                        ),
                        selected: _selected?.id == plan.id,
                        onSelected: (_) => _selectPlan(plan),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_selected != null) ...[
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _sectionCard(
                      title: CarePlansStrings.goalsSection,
                      action: canManage
                          ? AdminButton(
                              label: CarePlansStrings.addGoal,
                              icon: Icons.add,
                              kind: AdminButtonKind.ghost,
                              onPressed: _addGoalDialog,
                            )
                          : null,
                      child: _goals.isEmpty
                          ? Center(
                              child: Text(
                                CarePlansStrings.emptyGoals,
                                style: adminSoftCellStyle(),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _goals.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final g = _goals[i];
                                return ListTile(
                                  title: Text(
                                    g.title.isEmpty ? g.description : g.title,
                                    style: adminCellStyle(bold: true),
                                  ),
                                  subtitle: Text(
                                    '${g.description.isEmpty ? '' : '${g.description} · '}'
                                    'پیشرفت: ${CommerceFormat.qty(g.progress)}٪',
                                    style: adminSoftCellStyle(),
                                  ),
                                  trailing: CommerceStatusBadge(
                                    status: g.visibleToClient
                                        ? 'ACTIVE'
                                        : 'PENDING',
                                    label: g.visibleToClient
                                        ? CarePlansStrings.visibleToClient
                                        : CarePlansStrings.clinicalPrivate,
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _sectionCard(
                      title: CarePlansStrings.homeworkSection,
                      action: canManage
                          ? AdminButton(
                              label: CarePlansStrings.addHomework,
                              icon: Icons.add,
                              kind: AdminButtonKind.ghost,
                              onPressed: _addHomeworkDialog,
                            )
                          : null,
                      child: _homework.isEmpty
                          ? Center(
                              child: Text(
                                CarePlansStrings.emptyHomework,
                                style: adminSoftCellStyle(),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _homework.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final hw = _homework[i];
                                return ListTile(
                                  title: Text(
                                    hw.title,
                                    style: adminCellStyle(bold: true),
                                  ),
                                  subtitle: Text(
                                    hw.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: adminSoftCellStyle(),
                                  ),
                                  trailing: CommerceStatusBadge(
                                    status: hw.status == 'done'
                                        ? 'COMPLETED'
                                        : 'PENDING',
                                    label: CarePlansStrings.homeworkStatusLabel(
                                      hw.status,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? action,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AdminTokens.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: adminCellStyle(bold: true)),
                ),
                ?action,
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}
