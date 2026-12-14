// lib/app/pages/regions/components/_org_workflow_setup_dialog.dart
//
// دیالوگ مشترک «گردش‌کار اختصاصی» فرم‌های مرکز و موسسه. این بخش هیچ‌وقت تیک
// نیست: همیشه یک دکمه، همان دیالوگ را باز می‌کند و در آن نقشِ مسئول هر مرحله
// انتخاب (یا برای همان دامنه ساخته) می‌شود.
//
// دو حالت:
//   • deferred=true (فرم ایجاد): رکورد هنوز شناسه ندارد، پس دامنه‌ای هم برای
//     نقش وجود ندارد. کاربر فقط مراحل را انتخاب می‌کند و نتیجه به فرمِ مرجع
//     برمی‌گردد؛ درست پس از ذخیرهٔ رکورد همین دیالوگ با deferred=false باز
//     می‌شود تا نقش‌ها انتخاب و گردش‌کار ساخته شود.
//   • deferred=false: دامنه واقعی است؛ dropdown نقش‌های همین دامنه را می‌خواند
//     و دکمهٔ ‎+ نقش تازه را با همان دیالوگ «ایجاد نقش» در همین دامنه می‌سازد.
//     ثبت یعنی ساخت گردش‌کار اختصاصی (یا ذخیرهٔ گردش‌کار موجود).
//
// کانال دامنه مثل بقیهٔ بخش‌های سازمانی: `center_id`/`region_id` کوئری =
// دامنهٔ نشستِ درخواست‌کننده (CenterProvider) که لایه‌های دسترسی Django همان
// را می‌سنجند؛ مقصد با `target_*` (ساخت) و `for_*` (خواندن نقش‌ها) می‌رود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

// ============================================================
// 📌 نتیجهٔ دیالوگ
// ============================================================

/// یک مرحله آن‌طور که در دیالوگ انتخاب شده (حالت ایجاد: به فرمِ مرجع برمی‌گردد).
class OrgWorkflowStepPlan {
  const OrgWorkflowStepPlan({
    required this.featureCode,
    required this.featureTitle,
    required this.enabled,
    this.roleId,
    this.settings = const <String, dynamic>{},
  });

  final String featureCode;
  final String featureTitle;
  final bool enabled;
  final int? roleId;
  final Map<String, dynamic> settings;

  Map<String, dynamic> toPayload() => {
    'feature': featureCode,
    'enabled': enabled,
    'role_id': roleId,
    'settings': settings,
  };
}

/// خروجی دیالوگ. [saved] true یعنی گردش‌کار ساخته/به‌روز شد؛ در حالت
/// deferred فقط [steps] مهم است و چیزی در سرور نوشته نشده.
class OrgWorkflowSetupResult {
  const OrgWorkflowSetupResult({required this.saved, required this.steps});

  final bool saved;
  final List<OrgWorkflowStepPlan> steps;
}

// ============================================================
// 📌 باز کردن دیالوگ
// ============================================================

Future<OrgWorkflowSetupResult?> showOrgWorkflowSetupDialog(
  BuildContext context, {
  required bool deferred,
  required int centerId,
  required int regionId,
  required int requesterCenterId,
  required int requesterRegionId,
  required String entityLabel,
  required String workflowTitle,
  WorkflowModel? existing,
  List<OrgWorkflowStepPlan>? initialSteps,
}) {
  final stateKey = GlobalKey<_OrgWorkflowSetupBodyState>();
  final busy = ValueNotifier<bool>(false);

  void cancel() {
    if (busy.value) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  return showAdminDialog<OrgWorkflowSetupResult>(
    context,
    title: deferred
        ? 'مراحل گردش‌کار اختصاصی'
        : existing == null
        ? 'ایجاد گردش‌کار اختصاصی'
        : 'نقش مراحل گردش‌کار',
    subtitle: deferred
        ? 'مراحل را انتخاب کنید؛ نقش مسئول هر مرحله پس از ذخیرهٔ '
              '$entityLabel انتخاب می‌شود'
        : 'نقش مسئول هر مرحله را از نقش‌های همین $entityLabel انتخاب کنید',
    icon: Icons.account_tree_rounded,
    width: 780,
    height: 660,
    onClose: cancel,
    body: _OrgWorkflowSetupBody(
      key: stateKey,
      busy: busy,
      deferred: deferred,
      centerId: centerId,
      regionId: regionId,
      requesterCenterId: requesterCenterId,
      requesterRegionId: requesterRegionId,
      entityLabel: entityLabel,
      workflowTitle: workflowTitle,
      existing: existing,
      initialSteps: initialSteps,
    ),
    actions: [
      KitSecondaryButton(label: 'انصراف', onPressed: cancel),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: deferred
            ? 'ثبت مراحل'
            : existing == null
            ? 'ایجاد گردش‌کار اختصاصی'
            : 'ذخیره تغییرات',
        onPressed: () => stateKey.currentState?.submit(),
      ),
    ],
  );
}

// ============================================================
// 📌 بدنهٔ دیالوگ
// ============================================================

class _OrgWorkflowSetupBody extends StatefulWidget {
  const _OrgWorkflowSetupBody({
    super.key,
    required this.busy,
    required this.deferred,
    required this.centerId,
    required this.regionId,
    required this.requesterCenterId,
    required this.requesterRegionId,
    required this.entityLabel,
    required this.workflowTitle,
    this.existing,
    this.initialSteps,
  });

  final ValueNotifier<bool> busy;
  final bool deferred;

  /// دامنهٔ مقصد: مرکز `(id, -1)` یا موسسه `(-1, id)`.
  final int centerId;
  final int regionId;

  /// دامنهٔ نشستِ درخواست‌کننده — کانال بررسی دسترسی.
  final int requesterCenterId;
  final int requesterRegionId;

  final String entityLabel;
  final String workflowTitle;
  final WorkflowModel? existing;
  final List<OrgWorkflowStepPlan>? initialSteps;

  @override
  State<_OrgWorkflowSetupBody> createState() => _OrgWorkflowSetupBodyState();
}

class _OrgWorkflowSetupBodyState extends State<_OrgWorkflowSetupBody> {
  final WorkflowAdminService _service = WorkflowAdminService();

  List<_SetupStep> _steps = const [];
  List<WorkflowRoleOption> _roles = const [];

  /// تعریف لانه‌های بدون مرحله (مدیریت سامانه/بالینی) — از بک‌اند می‌آید.
  List<WorkflowRoleSlotModel> _slotDefs = const [];

  /// انتخاب‌های تغییر‌یافتهٔ لانه‌ها (کلید → نقش؛ null یعنی برداشتن).
  final Map<String, int?> _slotPicked = {};

  /// مقدار اولیهٔ هر لانه، تا فقط تفاوت‌ها نوشته شود.
  Map<String, int?> _slotSeed = const {};

  bool _loading = true;
  String _error = '';
  bool _creatingRole = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final steps = await _resolveTemplate();
      if (!mounted) return;
      setState(() {
        _steps = steps;
        _loading = false;
      });
      // در حالت deferred دامنه‌ای وجود ندارد که نقشی داشته باشد؛ خواندن
      // نقش‌ها فقط ۴۰۳/خالی می‌آید و کاربر را گمراه می‌کند.
      if (!widget.deferred) await _refreshRoles();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خواندن مراحل گردش‌کار ناموفق بود';
      });
    }
  }

  Future<void> _refreshRoles() async {
    try {
      final roles = await _service.roles(
        centerId: widget.requesterCenterId,
        regionId: widget.requesterRegionId,
        forCenterId: widget.centerId,
        forRegionId: widget.regionId,
      );
      if (!mounted) return;
      setState(() => _roles = roles);
    } on CommerceApiException {
      // نبودِ نقش فقط dropdown را خالی می‌کند؛ بقیهٔ دیالوگ کار می‌کند.
    }
  }

  /// لانه‌های بدون مرحله را از گردش‌کار خوانده‌شده برمی‌دارد (تعریف + مقدار اولیه).
  void _adoptSlots(List<WorkflowRoleSlotModel> defs) {
    _slotDefs = defs;
    _slotSeed = {for (final d in defs) d.key: d.roleId};
    _slotPicked.clear();
  }

  /// قالب مراحل: گردش‌کار اختصاصی موجود ← گردش‌کار فعال مدیریت کل ←
  /// رجیستری ویژگی‌ها. نقش‌های قالب بیرون از دامنهٔ مقصد‌اند، پس همیشه
  /// خاموش می‌شوند و کاربر از dropdown همین دامنه انتخاب می‌کند.
  Future<List<_SetupStep>> _resolveTemplate() async {
    final existing = widget.existing;
    if (existing != null) {
      _adoptSlots(existing.roleSlots);
      return [for (final s in existing.steps) _SetupStep.ofStep(s, keepRole: true)];
    }

    final template = await _globalTemplate();
    final plan = widget.initialSteps;
    if (plan == null || plan.isEmpty) return template;
    final byCode = {for (final p in plan) p.featureCode: p};
    return [
      for (final s in template)
        _SetupStep(
          code: s.code,
          title: s.title,
          canAssignRole: s.canAssignRole,
          locked: s.locked,
          settings: s.settings,
          // ویژگی قفل‌شده هیچ‌وقت خاموش نمی‌شود (validator خطا می‌دهد).
          enabled: s.locked ? true : (byCode[s.code]?.enabled ?? s.enabled),
        ),
    ];
  }

  Future<List<_SetupStep>> _globalTemplate() async {
    try {
      final global = await _service.globalWorkflow(
        centerId: widget.requesterCenterId,
        regionId: widget.requesterRegionId,
      );
      if (global != null) {
        // فقط «تعریف» لانه‌ها (کلید و برچسب) از گردش‌کار مدیریت کل برداشته
        // می‌شود؛ نقشِ آن دامنه بیرون از دامنهٔ مقصد است، پس خالی می‌ماند.
        _adoptSlots([
          for (final d in global.roleSlots)
            WorkflowRoleSlotModel(key: d.key, label: d.label),
        ]);
        return [
          for (final s in global.steps) _SetupStep.ofStep(s, keepRole: false),
        ];
      }
    } on CommerceApiException {
      // دامنهٔ جاری گردش‌کار فعال مدیریت کل را نمی‌بیند؛ به رجیستری می‌افتیم.
    }
    final features = await _service.features(
      centerId: widget.requesterCenterId,
      regionId: widget.requesterRegionId,
    );
    return [
      for (final f in features)
        _SetupStep(
          code: f.code,
          title: f.title,
          canAssignRole: f.canAssignRole,
          locked: f.isLocked,
          settings: f.defaultSettings,
          enabled: true,
        ),
    ];
  }

  /// دکمهٔ اصلی دیالوگ: در حالت deferred فقط انتخاب را برمی‌گرداند، وگرنه
  /// گردش‌کار را در دامنهٔ مقصد می‌سازد (یا گردش‌کار موجود را ذخیره می‌کند).
  Future<void> submit() async {
    if (_loading || _creatingRole) return;
    final plans = [for (final s in _steps) s.toPlan()];
    if (widget.deferred) {
      Navigator.of(context, rootNavigator: true).pop(
        OrgWorkflowSetupResult(saved: false, steps: plans),
      );
      return;
    }
    widget.busy.value = true;
    setState(() => _error = '');
    final payload = [for (final s in _steps) s.toPayload()];
    try {
      final existing = widget.existing;
      int? workflowId;
      if (existing == null) {
        final created = await _service
            .create(
              title: widget.workflowTitle,
              steps: payload,
              centerId: widget.requesterCenterId,
              regionId: widget.requesterRegionId,
              targetCenterId: widget.centerId,
              targetRegionId: widget.regionId,
            )
            .timeout(const Duration(seconds: 30));
        workflowId = created.id;
      } else {
        // گردش‌کارِ در حال استفاده نسخهٔ تازه می‌شود؛ لانه‌ها باید روی
        // شناسهٔ همان نسخهٔ جدید نوشته شوند، نه رکورد قدیمی.
        final saved = await _service
            .update(
              existing.id,
              steps: payload,
              centerId: widget.requesterCenterId,
              regionId: widget.requesterRegionId,
            )
            .timeout(const Duration(seconds: 30));
        workflowId = saved.id;
      }
      // لانه‌های بدون مرحله (مدیریت سامانه/بالینی) بعد از ساخت/ذخیرهٔ
      // گردش‌کار نوشته می‌شوند؛ کدِ نقش را همان‌جا بک‌اند می‌سازد.
      await _writeSlots(workflowId);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(
        OrgWorkflowSetupResult(saved: true, steps: plans),
      );
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      // منبع حقیقت پیام، validator بک‌اند است (خطاهای دامنهٔ نقش هم همین‌جا).
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'ذخیرهٔ گردش‌کار ناموفق بود');
    } finally {
      widget.busy.value = false;
    }
  }

  /// فقط لانه‌هایی که نسبت به مقدار اولیه عوض شده‌اند نوشته می‌شوند
  /// (null = برداشتن نقش؛ بک‌اند کدِ manager/clinical را بازمی‌نویسد).
  Future<void> _writeSlots(int? workflowId) async {
    if (workflowId == null) return;
    final dirty = <String, int?>{
      for (final e in _slotPicked.entries)
        if (e.value != _slotSeed[e.key]) e.key: e.value,
    };
    if (dirty.isEmpty) return;
    await _service
        .setRoleSlots(
          workflowId,
          slots: dirty,
          centerId: widget.requesterCenterId,
          regionId: widget.requesterRegionId,
        )
        .timeout(const Duration(seconds: 30));
  }

  /// ایجاد نقش در همان دامنهٔ مقصد — از خودِ دیالوگ ایجاد نقش.
  Future<void> _createRoleFor({
    required String presetName,
    required void Function(int roleId) assign,
  }) async {
    if (_creatingRole) return;
    setState(() => _creatingRole = true);
    RoleModel? created;
    try {
      await showRoleFormDialog(
        context,
        presetName: presetName,
        centerId: widget.centerId,
        regionId: widget.regionId,
        scopeNote:
            'نقش در دامنهٔ همین ${widget.entityLabel} ثبت می‌شود؛ فقط نقش‌های '
            'همین دامنه می‌توانند مرحلهٔ گردش‌کار اختصاصی آن را پیش ببرند.',
        onCreated: (r) => created = r,
      );
    } finally {
      if (mounted) setState(() => _creatingRole = false);
    }
    await _refreshRoles();
    if (created != null && mounted) assign(created!.id);
  }

  Future<void> _createRole(_SetupStep step) => _createRoleFor(
    presetName: step.title,
    assign: (id) => setState(() => step.roleId = id),
  );

  /// نقش تازه برای یکی از لانه‌های بدون مرحله (مدیریت سامانه/بالینی).
  Future<void> _createSlotRole(String slotKey) => _createRoleFor(
    presetName: _slotDefs.firstWhere((d) => d.key == slotKey).label,
    assign: (id) => setState(() => _slotPicked[slotKey] = id),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }
    final enabledCount = _steps.where((s) => s.enabled).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            '${widget.workflowTitle} · دامنهٔ این ${widget.entityLabel} · '
            '${DialogKit.fa(enabledCount)} مرحلهٔ فعال از '
            '${DialogKit.fa(_steps.length)}',
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: DialogKit.muted,
            ),
          ),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ErrorCard(error: _error, onRetry: _load),
          ),
        if (widget.deferred)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KitNotice(
              icon: Icons.info_outline_rounded,
              title: 'نقش مسئول پس از ذخیرهٔ ${widget.entityLabel} انتخاب می‌شود',
              message:
                  'پیش از ساخته شدن ${widget.entityLabel}، دامنه‌ای برای نقش '
                  'وجود ندارد. همین‌جا فقط مرحله‌ها را انتخاب کنید؛ بلافاصله '
                  'پس از ذخیره، همین دیالوگ با نقش‌های واقعی باز می‌شود.',
            ),
          ),
        if (_steps.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'هیچ مرحله‌ای از بک‌اند نخوانده شد؛ از صفحهٔ «ویژگی‌های گردش‌کار» '
              'را بررسی کنید.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
            ),
          )
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              children: [
                if (!widget.deferred && _slotDefs.isNotEmpty)
                  _SlotsCard(
                    defs: _slotDefs,
                    roles: _roles,
                    entityLabel: widget.entityLabel,
                    valueOf: (key) => _slotPicked.containsKey(key)
                        ? _slotPicked[key]
                        : _slotSeed[key],
                    onChanged: (key, roleId) =>
                        setState(() => _slotPicked[key] = roleId),
                    onCreateRole: _createSlotRole,
                  ),
                for (var i = 0; i < _steps.length; i++)
                  _SetupStepTile(
                    index: i,
                    step: _steps[i],
                    roles: _roles,
                    deferred: widget.deferred,
                    noRoleYet: _roles.isEmpty,
                    entityLabel: widget.entityLabel,
                    onToggle: (v) => setState(() => _steps[i].enabled = v),
                    onRole: (v) => setState(() => _steps[i].roleId = v),
                    onCreateRole: () => _createRole(_steps[i]),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// 📌 حالت داخلی یک مرحله
// ============================================================

class _SetupStep {
  _SetupStep({
    required this.code,
    required this.title,
    required this.canAssignRole,
    required this.locked,
    required this.settings,
    required this.enabled,
    this.roleId,
  });

  factory _SetupStep.ofStep(WorkflowStepModel s, {required bool keepRole}) =>
      _SetupStep(
        code: s.featureCode,
        title: s.featureTitle,
        canAssignRole: s.canAssignRole,
        locked: s.isLocked,
        settings: s.settings,
        // ویژگی قفل‌شده همیشه فعال می‌ماند.
        enabled: s.isLocked ? true : s.enabled,
        roleId: keepRole ? s.roleId : null,
      );

  final String code;
  final String title;
  final bool canAssignRole;
  final bool locked;
  final Map<String, dynamic> settings;
  bool enabled;
  int? roleId;

  OrgWorkflowStepPlan toPlan() => OrgWorkflowStepPlan(
    featureCode: code,
    featureTitle: title,
    enabled: enabled,
    roleId: roleId,
    settings: settings,
  );

  Map<String, dynamic> toPayload() => toPlan().toPayload();
}

// ============================================================
// 📌 رندرها
// ============================================================

class _SetupStepTile extends StatelessWidget {
  const _SetupStepTile({
    required this.index,
    required this.step,
    required this.roles,
    required this.deferred,
    required this.noRoleYet,
    required this.entityLabel,
    required this.onToggle,
    required this.onRole,
    required this.onCreateRole,
  });

  final int index;
  final _SetupStep step;
  final List<WorkflowRoleOption> roles;

  /// حالت ایجاد: dropdown نقش نشان داده نمی‌شود (دامنه هنوز نقش ندارد).
  final bool deferred;
  final bool noRoleYet;
  final String entityLabel;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int?> onRole;
  final VoidCallback onCreateRole;

  @override
  Widget build(BuildContext context) {
    final showRole = !deferred && step.enabled && step.canAssignRole;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: step.enabled ? Colors.white : DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(
          color: step.enabled ? DialogKit.cardBorder : DialogKit.noticeBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  DialogKit.fa(index + 1),
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DialogKit.muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.optionTitleSize,
                    fontWeight: FontWeight.w800,
                    color: step.enabled ? const Color(0xFF2C3E50) : DialogKit.muted,
                  ),
                ),
              ),
              if (step.locked)
                const _LockedLabel()
              else
                KitToggle(value: step.enabled, onChanged: onToggle),
            ],
          ),
          if (showRole) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const SizedBox(
                  width: 96,
                  child: Text(
                    'نقش مسئول',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: DialogKit.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: AdminDropdown<int>(
                    value: step.roleId ?? 0,
                    items: [
                      const (0, '— بدون نقش (پیش‌فرض سامانه) —'),
                      for (final r in roles) (r.id, r.name),
                    ],
                    onChanged: (v) => onRole(v == null || v == 0 ? null : v),
                  ),
                ),
                const SizedBox(width: 2),
                // دامنهٔ تازه ممکن است هنوز هیچ نقشی نداشته باشد؛ نقش با همان
                // دیالوگ ایجاد نقش در همین دامنه ساخته می‌شود.
                IconButton(
                  tooltip: 'ایجاد نقش تازه در همین دامنه',
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  color: DialogKit.toggleOn,
                  visualDensity: VisualDensity.compact,
                  onPressed: onCreateRole,
                ),
              ],
            ),
            if (noRoleYet)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'این دامنه هنوز نقشی ندارد؛ با دکمهٔ ‎+ نقش مسئول را بسازید '
                  'تا خودکار روی همین مرحله بنشیند.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11.5,
                    color: DialogKit.muted,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// کارت «نقش‌های عمومی این $entityLabel»: جایگاه‌هایی که مرحلهٔ خطی ندارند
/// (مدیریت سامانه و بالینی). فهرست و برچسبش را بک‌اند می‌فرستد؛ انتخاب نقش
/// اینجا با همان `role-slots` ذخیره می‌شود و کدِ نقش را بک‌اند می‌سازد.
class _SlotsCard extends StatelessWidget {
  const _SlotsCard({
    required this.defs,
    required this.roles,
    required this.entityLabel,
    required this.valueOf,
    required this.onChanged,
    required this.onCreateRole,
  });

  final List<WorkflowRoleSlotModel> defs;
  final List<WorkflowRoleOption> roles;
  final String entityLabel;
  final int? Function(String key) valueOf;
  final void Function(String key, int? roleId) onChanged;
  final ValueChanged<String> onCreateRole;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 16,
                color: DialogKit.noticeText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'نقش‌های عمومی $entityLabel',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.fieldLabelSize,
                    fontWeight: FontWeight.w800,
                    color: DialogKit.noticeText,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final d in defs)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      d.label,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: DialogKit.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: AdminDropdown<int>(
                      value: valueOf(d.key) ?? 0,
                      items: [
                        const (0, '— بدون نقش (پیش‌فرض سامانه) —'),
                        for (final r in roles) (r.id, r.name),
                      ],
                      onChanged: (v) =>
                          onChanged(d.key, v == null || v == 0 ? null : v),
                    ),
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    tooltip: 'ایجاد نقش تازه در همین دامنه',
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    color: DialogKit.toggleOn,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onCreateRole(d.key),
                  ),
                ],
              ),
            ),
          const Text(
            'این نقش‌ها مرحلهٔ گردش‌کار ندارند؛ با انتخاب، کدِ نقش '
            '(manager/clinical) خودکار ثبت می‌شود.',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 11.5,
              color: DialogKit.muted,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedLabel extends StatelessWidget {
  const _LockedLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: DialogKit.toggleOn.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'اجباری',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: DialogKit.toggleOn,
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: DialogKit.required),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.noticeText,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('تلاش دوباره')),
        ],
      ),
    );
  }
}
