// lib/app/pages/matchmaking/views/workflow/workflow_steps_dialog.dart
// «مدیریت مراحل گردش‌کار» — ترتیب خطی با Drag & Drop واقعی، سوییچ ویژگی‌های
// اختیاری، نقش مسئول و تنظیمات داخلی هر ویژگی.
// هر تغییر بلافاصله به endpoint خودش می‌رود و پاسخ بک‌اند جای حالت محلی را
// می‌گیرد؛ اگر گردش‌کار در حال استفاده باشد بک‌اند نسخهٔ تازه می‌سازد و
// شناسهٔ جاری همین‌جا عوض می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_admin_shared.dart';

/// دیالوگ باز می‌شود با شناسهٔ گردش‌کار؛ نتیجه = «چیزی تغییر کرد؟».
/// دامنهٔ درخواست را صفحهٔ صدازننده از CenterProvider می‌گیرد و پاس می‌دهد.
/// [forCenterId]/[forRegionId] دامنهٔ **مقصد** (همان رکورد) است؛ فقط وقتی داده
/// می‌شود که پنل از دامنهٔ دیگری (دیالوگ مرکز/موسسه) باز شده است.
Future<bool?> showWorkflowStepsDialog(
  BuildContext context, {
  required int workflowId,
  required int centerId,
  required int regionId,
  int? forCenterId,
  int? forRegionId,
}) {
  final stateKey = GlobalKey<_WorkflowStepsBodyState>();
  final busy = ValueNotifier<bool>(false);

  void close() {
    if (busy.value) return;
    Navigator.of(context, rootNavigator: true).pop(
      stateKey.currentState?.changed ?? false,
    );
  }

  return showAdminDialog<bool>(
    context,
    title: 'مدیریت مراحل گردش‌کار',
    subtitle: 'ترتیب، نقش مسئول و تنظیمات هر ویژگی',
    icon: Icons.linear_scale_rounded,
    width: 780,
    height: 680,
    onClose: close,
    body: _WorkflowStepsBody(
      key: stateKey,
      busy: busy,
      workflowId: workflowId,
      centerId: centerId,
      regionId: regionId,
      forCenterId: forCenterId,
      forRegionId: forRegionId,
    ),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: close),
    ],
  );
}

class _WorkflowStepsBody extends StatefulWidget {
  const _WorkflowStepsBody({
    super.key,
    required this.busy,
    required this.workflowId,
    required this.centerId,
    required this.regionId,
    this.forCenterId,
    this.forRegionId,
  });

  final ValueNotifier<bool> busy;
  final int workflowId;

  /// دامنهٔ نشست (خودِ کاربر) — لایه‌های دسترسی Django همین را می‌سنجند.
  final int centerId;
  final int regionId;

  /// دامنهٔ مقصد؛ null یعنی همان دامنهٔ نشست (صفحهٔ «گردش‌کارها»).
  final int? forCenterId;
  final int? forRegionId;

  @override
  State<_WorkflowStepsBody> createState() => _WorkflowStepsBodyState();
}

class _WorkflowStepsBodyState extends State<_WorkflowStepsBody> {
  final WorkflowAdminService _service = WorkflowAdminService();

  WorkflowModel? _workflow;
  List<WorkflowRoleOption> _roles = const [];
  bool _loading = true;
  String _error = '';
  String _notice = '';

  /// گارد دوتایی‌کلیک روی درگ و سوییچ‌ها.
  bool _pending = false;

  /// دیالوگ «ایجاد نقش» سریع فقط یکی یکی باز می‌شود.
  bool _creatingRole = false;

  /// اگر تغییری اعمال شده باشد، صفحهٔ مرجع با بستن دیالوگ بازخوانی می‌کند.
  bool changed = false;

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
      final workflow = await _service.detail(
        widget.workflowId,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      setState(() {
        _workflow = workflow;
        _loading = false;
      });
      await _refreshRoles();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// نقش‌ها را از دامنهٔ خودِ گردش‌کار (مرکز/منطقه/سراسری) دوباره می‌خواند؛
  /// بعد از ایجاد نقش تازه یا ساخت گردش‌کار برای مرکز نوپا. خواندن در کانال
  /// مقصد (for_*) انجام می‌شود تا دامنهٔ نشستِ درخواست‌کننده دست‌نخورده بماند.
  Future<void> _refreshRoles() async {
    final workflow = _workflow;
    if (workflow == null) return;
    try {
      final roles = await _service.roles(
        centerId: widget.centerId,
        regionId: widget.regionId,
        forCenterId: workflow.centerId,
        forRegionId: workflow.regionId,
      );
      if (!mounted) return;
      setState(() => _roles = roles);
    } on CommerceApiException {
      // نبودِ نقش فقط Dropdown را خالی می‌کند؛ بقیهٔ دیالوگ کار می‌کند.
    }
  }

  /// ایجاد سریع نقش در همان دامنهٔ گردش‌کار (مرکز تازه ممکن است هیچ نقشی
  /// نداشته باشد)؛ کد/شناسه را بک‌اند از همین جایگاه می‌سازد و دامنه از
  /// خودِ گردش‌کار گرفته می‌شود، نه CenterProvider. نقش تازه بلافاصله روی
  /// همین مرحله می‌نشیند.
  Future<void> _quickCreateRole(WorkflowStepModel step) async {
    final workflow = _workflow;
    if (_pending || _creatingRole || workflow == null) return;
    setState(() => _creatingRole = true);
    RoleModel? created;
    try {
      await showRoleFormDialog(
        context,
        presetName: step.featureTitle,
        centerId: workflow.centerId,
        regionId: workflow.regionId,
        scopeNote:
            'نقش در دامنهٔ «${workflow.scopeLabel}» ثبت می‌شود — همان دامنهٔ '
            'خودِ گردش‌کار، نه Center انتخاب‌شده در پنل.',
        onCreated: (r) => created = r,
      );
    } finally {
      if (mounted) setState(() => _creatingRole = false);
    }
    await _refreshRoles();
    if (created != null && mounted) {
      _setRole(step, created!.id);
    }
  }

  /// یک اکشن نوشتنی تک‌مرحله‌ای روی گردش‌کار جاری.
  Future<void> _apply(Future<WorkflowModel> Function(WorkflowModel w) action) async {
    final current = _workflow;
    if (_pending || current == null) return;
    setState(() => _pending = true);
    widget.busy.value = true;
    try {
      final result = await action(current);
      if (!mounted) return;
      setState(() {
        _workflow = result;
        _pending = false;
        changed = true;
        _notice = result.replacesOlder
            ? 'گردش‌کار در حال استفاده بود؛ نسخهٔ تازه ساخته و فعال شد. '
                  'پرونده‌های جاری همان مسیر قبلی را ادامه می‌دهند.'
            : '';
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => _pending = false);
      CommerceErrorHandler.show(context, e);
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _toggle(WorkflowStepModel step, bool enabled) => _apply(
    (w) => _service.toggleFeature(
      w.id,
      step.featureCode,
      enabled: enabled,
      centerId: widget.centerId,
      regionId: widget.regionId,
    ),
  );

  Future<void> _setRole(WorkflowStepModel step, int? roleId) => _apply(
    (w) => _service.setRole(
      w.id,
      step.featureCode,
      roleId: roleId,
      centerId: widget.centerId,
      regionId: widget.regionId,
    ),
  );

  Future<void> _setSettings(
    WorkflowStepModel step,
    Map<String, dynamic> settings,
  ) =>
      _apply(
        (w) => _service.setSettings(
          w.id,
          step.featureCode,
          settings: settings,
          centerId: widget.centerId,
          regionId: widget.regionId,
        ),
      );

  /// انتخاب نقشِ مدیر سامانه / بالینی (لانهٔ روی خودِ گردش‌کار).
  /// بک‌اند از همین تخصیص کدِ نقش (`manager`/`clinical`) را می‌نویسد.
  Future<void> _setSlot(WorkflowRoleSlotModel slot, int? roleId) => _apply(
    (w) => _service.setRoleSlots(
      w.id,
      slots: {slot.key: roleId},
      centerId: widget.centerId,
      regionId: widget.regionId,
    ),
  );

  /// Drag & Drop واقعی؛ جای ویژگی‌های با جایگاه ثابت عوض نمی‌شود.
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    final workflow = _workflow;
    if (_pending || workflow == null) return;
    if (oldIndex == newIndex) return;
    final steps = workflow.steps;
    if (oldIndex >= steps.length || newIndex >= steps.length) return;
    if (!steps[oldIndex].isMovable || !steps[newIndex].isMovable) {
      setState(() => _notice = 'جایگاه این ویژگی قفل است و جابه‌جا نمی‌شود.');
      return;
    }
    final reordered = [...steps];
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    setState(() => _pending = true);
    widget.busy.value = true;
    try {
      final result = await _service.reorder(
        workflow.id,
        features: [for (final s in reordered) s.featureCode],
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      setState(() {
        _workflow = result;
        _pending = false;
        changed = true;
        _notice = result.replacesOlder
            ? 'گردش‌کار در حال استفاده بود؛ نسخهٔ تازه ساخته و فعال شد.'
            : '';
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _workflow = workflow;
        _pending = false;
      });
      CommerceErrorHandler.show(context, e);
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final workflow = _workflow;
    if (_loading || _error.isNotEmpty || workflow == null) {
      return CommerceFeedbackBody(
        loading: _loading,
        error: _error,
        onRetry: _load,
        child: const SizedBox.shrink(),
      );
    }
    final steps = workflow.steps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${workflow.title} · ${workflow.scopeLabel} · '
                  '${DialogKit.fa(workflow.enabledCount)} مرحلهٔ فعال از '
                  '${DialogKit.fa(steps.length)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    color: DialogKit.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CommerceStatusBadge(
                  status: workflow.isActive ? 'ACTIVE' : 'INACTIVE'),
            ],
          ),
        ),
        if (_notice.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: KitNotice(title: _notice),
          ),
        if (workflow.roleSlots.isNotEmpty) ...[
          // نقش‌هایی که مرحلهٔ خطی ندارند (مدیر سامانه / بالینی): روی خودِ
          // گردش‌کار ذخیره می‌شوند و کدِ نقش را می‌گیرند. فهرست و برچسبش را
          // بک‌اند می‌فرستد؛ اینجا چیزی hard-code نیست.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _RoleSlotsCard(
              slots: workflow.roleSlots,
              roles: _roles,
              locked: _pending,
              onRole: _setSlot,
            ),
          ),
        ],
        Expanded(
          child: ReorderableListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            buildDefaultDragHandles: false,
            onReorderItem: _onReorder,
            children: [
              for (var i = 0; i < steps.length; i++)
                _StepTile(
                  key: ValueKey('step-${steps[i].featureCode}'),
                  index: i,
                  step: steps[i],
                  roles: _roles,
                  locked: _pending,
                  onToggle: () => _toggle(steps[i], !steps[i].enabled),
                  onRole: (v) => _setRole(steps[i], v),
                  onSettings: (s) => _setSettings(steps[i], s),
                  onCreateRole:
                      _creatingRole ? null : () => _quickCreateRole(steps[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// کارت «نقش‌های عمومی گردش‌کار»: مدیر سامانه و بالینی.
/// این دو جایگاه مرحلهٔ خطی ندارند؛ انتخاب نقش اینجا ذخیره می‌شود و
/// بک‌اند کدِ `Role` را از همان تخصیص می‌سازد (manager / clinical).
class _RoleSlotsCard extends StatelessWidget {
  const _RoleSlotsCard({
    required this.slots,
    required this.roles,
    required this.locked,
    required this.onRole,
  });

  final List<WorkflowRoleSlotModel> slots;
  final List<WorkflowRoleOption> roles;
  final bool locked;
  final void Function(WorkflowRoleSlotModel slot, int? roleId) onRole;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AdminTokens.bluePale,
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final slot in slots)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _FieldRow(
                label: slot.label,
                child: Row(
                  children: [
                    Expanded(
                      child: AdminDropdown<int>(
                        value: slot.roleId ?? 0,
                        items: [
                          (0, '— بدون نقش (پیش‌فرض سامانه) —'),
                          for (final r in roles) (r.id, r.name),
                        ],
                        onChanged: (v) {
                          if (locked) return;
                          onRole(slot, v == null || v == 0 ? null : v);
                        },
                      ),
                    ),
                    if (slot.roleCode.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(
                        'کد: ${slot.roleCode}',
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 11,
                          color: AdminTokens.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const Text(
            'این نقش‌ها مرحلهٔ گردش‌کار ندارند؛ با انتخاب، کدِ نقش '
            '(manager/clinical) خودکار ثبت می‌شود.',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 11.5,
              color: DialogKit.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    super.key,
    required this.index,
    required this.step,
    required this.roles,
    required this.locked,
    required this.onToggle,
    required this.onRole,
    required this.onSettings,
    this.onCreateRole,
  });

  final int index;
  final WorkflowStepModel step;
  final List<WorkflowRoleOption> roles;

  /// در جریان یک درخواست نوشتنی، همهٔ کنترل‌ها ساکن می‌شوند.
  final bool locked;
  final VoidCallback onToggle;
  final ValueChanged<int?> onRole;
  final ValueChanged<Map<String, dynamic>> onSettings;

  /// ایجاد سریع نقش در دامنهٔ خودِ گردش‌کار؛ null یعنی غیرفعال (مشغول).
  final VoidCallback? onCreateRole;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: step.enabled ? AdminTokens.card : AdminTokens.headerBg,
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        border: Border.all(color: AdminTokens.border),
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
                    color: DialogKit.labelMuted,
                  ),
                ),
              ),
              if (step.isMovable)
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.drag_handle_rounded,
                      size: 20,
                      color: AdminTokens.muted,
                    ),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.lock_outline_rounded,
                      size: 17, color: AdminTokens.muted),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  step.featureTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: step.enabled
                        ? AdminTokens.ink
                        : AdminTokens.muted,
                  ),
                ),
              ),
              if (step.isLocked)
                const _MandatoryLabel()
              else
                KitToggle(value: step.enabled, onChanged: (_) => onToggle()),
            ],
          ),
          if (step.enabled && step.canAssignRole) ...[
            const SizedBox(height: 10),
            _FieldRow(
              label: 'نقش مسئول',
              child: Row(
                children: [
                  Expanded(
                    child: AdminDropdown<int>(
                      value: step.roleId ?? 0,
                      items: [
                        (0, '— بدون نقش (پیش‌فرض سامانه) —'),
                        for (final r in roles) (r.id, r.name),
                      ],
                      onChanged: (v) {
                        if (locked) return;
                        onRole(v == null || v == 0 ? null : v);
                      },
                    ),
                  ),
                  const SizedBox(width: 2),
                  // مرکز/منطقهٔ تازه ممکن است هنوز هیچ نقشی نداشته باشد؛
                  // همین‌جا نقش در دامنهٔ خودِ گردش‌کار ساخته می‌شود.
                  IconButton(
                    tooltip: 'ایجاد نقش تازه در همین دامنه',
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    color: AdminTokens.blue,
                    visualDensity: VisualDensity.compact,
                    onPressed: (locked || onCreateRole == null)
                        ? null
                        : onCreateRole,
                  ),
                ],
              ),
            ),
            if (roles.isEmpty)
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
          if (step.enabled && step.hasSettings) ...[
            const SizedBox(height: 10),
            for (final field in step.settingsSchema)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _SettingControl(
                  field: field,
                  step: step,
                  locked: locked,
                  onSettings: onSettings,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: DialogKit.labelMuted,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// برچسب ویژگی اجباری — سوییچ ندارد و هیچ گردش‌کاری بدون آن معتبر نیست.
class _MandatoryLabel extends StatelessWidget {
  const _MandatoryLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AdminTokens.bluePale,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'اجباری',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AdminTokens.blue,
        ),
      ),
    );
  }
}

/// رندرر تنظیمات بر اساس `type` اعلام‌شده از بک‌اند، نه کد ویژگیِ hard-code.
class _SettingControl extends StatelessWidget {
  const _SettingControl({
    required this.field,
    required this.step,
    required this.locked,
    required this.onSettings,
  });

  final WorkflowSettingField field;
  final WorkflowStepModel step;
  final bool locked;
  final ValueChanged<Map<String, dynamic>> onSettings;

  Map<String, dynamic> _with(Object? value) {
    final merged = Map<String, dynamic>.from(step.settings);
    for (final f in step.settingsSchema) {
      merged.putIfAbsent(f.key, () => f.value);
    }
    merged[field.key] = value;
    return merged;
  }

  Object? _current() => step.settings[field.key] ?? field.value;

  @override
  Widget build(BuildContext context) {
    final label = workflowSettingLabel(field.key);
    if (field.isBool) {
      return _FieldRow(
        label: label,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: KitToggle(
            value: _current() == true,
            onChanged: locked ? (_) {} : (v) => onSettings(_with(v)),
          ),
        ),
      );
    }
    final choices = field.choices;
    if (choices.isEmpty) {
      return _FieldRow(
        label: label,
        child: Text(
          '${_current() ?? '—'}',
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            color: AdminTokens.muted,
          ),
        ),
      );
    }
    final current = '${_current() ?? ''}';
    return _FieldRow(
      label: label,
      child: AdminDropdown<String>(
        value: choices.contains(current) ? current : choices.first,
        items: [
          for (final c in choices) (c, workflowChoiceLabel(c)),
        ],
        onChanged: (v) {
          if (locked) return;
          onSettings(_with(v));
        },
      ),
    );
  }
}
