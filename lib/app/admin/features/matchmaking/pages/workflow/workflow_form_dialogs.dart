// lib/app/pages/matchmaking/views/workflow/workflow_form_dialogs.dart
// دو دیالوگ «ایجاد گردش‌کار» و «ویرایش گردش‌کار». ترتیب و تنظیمات مراحل در
// دیالوگ سوم (مدیریت مراحل) است؛ این‌جا فقط عنوان و ترکیب ویژگی‌ها.
// دامنهٔ درخواست را صفحهٔ صدازننده از CenterProvider می‌گیرد و پاس می‌دهد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// دامنهٔ هدفِ ساخت گردش‌کار: مدیریت کل، یک منطقه یا یک مرکز مشخص.
class _WorkflowTarget {
  const _WorkflowTarget({
    required this.label,
    required this.centerId,
    required this.regionId,
  });

  final String label;
  final int centerId;
  final int regionId;

  bool get isGlobal => centerId == -1 && regionId == 0;
  bool get isRegion => centerId == -1 && regionId > 0;
}

// ============================================================
// ➕ ایجاد گردش‌کار
// ============================================================

Future<bool?> showWorkflowCreateDialog(
  BuildContext context, {
  required List<WorkflowFeatureModel> features,
  required List<WorkflowModel> workflows,
  required int centerId,
  required int regionId,
  bool isGlobalScope = false,
}) {
  final formKey = GlobalKey<_WorkflowCreateFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ایجاد گردش‌کار',
    subtitle: 'ترکیب ویژگی‌ها را انتخاب کنید؛ ترتیب بعداً جابه‌جا می‌شود',
    icon: Icons.account_tree_outlined,
    width: 640,
    height: 700,
    body: _WorkflowCreateForm(
      key: formKey,
      busy: busy,
      features: features,
      workflows: workflows,
      centerId: centerId,
      regionId: regionId,
      isGlobalScope: isGlobalScope,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ایجاد',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _WorkflowCreateForm extends StatefulWidget {
  const _WorkflowCreateForm({
    super.key,
    required this.busy,
    required this.features,
    required this.workflows,
    required this.centerId,
    required this.regionId,
    this.isGlobalScope = false,
  });

  final ValueNotifier<bool> busy;
  final List<WorkflowFeatureModel> features;
  final List<WorkflowModel> workflows;
  final int centerId;
  final int regionId;
  final bool isGlobalScope;

  @override
  State<_WorkflowCreateForm> createState() => _WorkflowCreateFormState();
}

class _WorkflowCreateFormState extends State<_WorkflowCreateForm> {
  final TextEditingController _title = TextEditingController();
  final WorkflowAdminService _service = WorkflowAdminService();
  final CloudService _cloud = CloudService();

  /// کد ویژگی → فعال/غیرفعال (ویژگی‌های قفل همیشه فعال‌اند).
  late final Map<String, bool> _enabled = {
    for (final f in widget.features) f.code: true,
  };

  /// نقش و تنظیمات کپی‌شده از گردش‌کار مبدأ؛ خالی یعنی پیش‌فرض بک‌اند.
  final Map<String, int?> _roles = {};
  final Map<String, Map<String, dynamic>> _settings = {};

  /// دامنهٔ هدف ساخت — فقط وقتی از «مدیریت کل» می‌شود مرکز انتخاب کرد.
  List<_WorkflowTarget> _targets = const [];
  _WorkflowTarget? _target;
  bool _targetsLoading = false;
  String _targetsError = '';

  String? _copyFromId;
  String? _titleErr;
  String _err = '';

  @override
  void initState() {
    super.initState();
    if (widget.isGlobalScope) {
      _loadTargets();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  /// فهرست مناطق و مراکز برای انتخاب دامنهٔ گردش‌کار — فقط از «مدیریت کل».
  Future<void> _loadTargets() async {
    setState(() {
      _targetsLoading = true;
      _targetsError = '';
    });
    try {
      // مناطق و مراکز موازی خوانده می‌شوند؛ دامنهٔ منطقه سنچلر
      // (center=-1, region>0) است و ساخت گردش‌کار در آن مجاز.
      final results = await Future.wait([
        _cloud.getRegions(
          centerId: widget.centerId,
          regionId: widget.regionId,
        ),
        _cloud.getCenters(
          centerId: widget.centerId,
          regionContextId: widget.regionId,
        ),
      ]);
      final regions = (results[0]['results'] is List
              ? results[0]['results'] as List
              : const <dynamic>[])
          .whereType<RegionModel>()
          .where((r) => r.isActive)
          .toList();
      final centers = (results[1]['results'] is List
              ? results[1]['results'] as List
              : const <dynamic>[])
          .whereType<CenterModel>()
          .toList();
      if (!mounted) return;
      setState(() {
        _targets = [
          const _WorkflowTarget(
            label: 'مدیریت کل (سراسری)',
            centerId: -1,
            regionId: 0,
          ),
          for (final r in regions)
            _WorkflowTarget(
              label: 'موسسه: ${r.name}',
              centerId: -1,
              regionId: r.id,
            ),
          for (final c in centers)
            _WorkflowTarget(
              label: c.name,
              centerId: c.id,
              regionId: -1,
            ),
        ];
        _target = _targets.isEmpty ? null : _targets.first;
        _targetsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _targetsLoading = false;
        _targetsError = 'خطا در دریافت فهرست موسسه‌ها و مراکز';
      });
    }
  }

  /// ترتیب پیش‌فرض را بک‌اند اعلام کرده است (default_position).
  List<WorkflowFeatureModel> get _ordered =>
      [...widget.features]
        ..sort((a, b) => a.defaultPosition.compareTo(b.defaultPosition));

  /// کلید یکتا برای Dropdown دامنهٔ هدف.
  String _keyOf(_WorkflowTarget t) => '${t.centerId}:${t.regionId}';

  WorkflowModel? get _copySource {
    for (final w in widget.workflows) {
      if ('${w.id}' == _copyFromId) return w;
    }
    return null;
  }

  void _copyFrom(String? id) {
    setState(() {
      _copyFromId = id;
      _roles.clear();
      _settings.clear();
      for (final code in _enabled.keys.toList()) {
        _enabled[code] = true;
      }
      final source = _copySource;
      if (source == null) return;
      for (final step in source.steps) {
        _enabled[step.featureCode] = step.enabled;
        _roles[step.featureCode] = step.roleId;
        _settings[step.featureCode] = step.settings;
      }
      if (_title.text.trim().isEmpty) {
        _title.text = '${source.title} (نسخهٔ تازه)';
      }
    });
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleErr = 'عنوان گردش‌کار الزامی است');
      return;
    }
    widget.busy.value = true;
    setState(() {
      _err = '';
      _titleErr = null;
    });
    final steps = [
      for (final f in _ordered)
        {
          'feature': f.code,
          'enabled': f.isLocked ? true : (_enabled[f.code] ?? true),
          'role_id': _roles[f.code],
          'settings': _settings[f.code] ?? const <String, dynamic>{},
        },
    ];
    try {
      await _service.create(
        title: title,
        steps: steps,
        centerId: widget.centerId,
        regionId: widget.regionId,
        targetCenterId: _target?.centerId,
        targetRegionId: _target?.regionId,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _title,
            label: 'عنوان گردش‌کار',
            hint: 'مثلاً گردش‌کار کوتاه بدون منشی',
            icon: Icons.text_fields_rounded,
            required: true,
            errorText: _titleErr,
            onChanged: (_) {
              if (_titleErr != null) setState(() => _titleErr = null);
            },
          ),
          if (widget.isGlobalScope) ...[
            const SizedBox(height: 14),
            const KitFieldLabel('این گردش‌کار مال کدام دامنه است'),
            const SizedBox(height: 6),
            if (_targetsLoading)
              const Text(
                'در حال دریافت فهرست مراکز…',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.muted,
                ),
              )
            else if (_targetsError.isNotEmpty)
              Text(
                _targetsError,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.required,
                ),
              )
            else
              AdminDropdown<String>(
                value: _target == null ? '' : _keyOf(_target!),
                items: [
                  for (final t in _targets) (_keyOf(t), t.label),
                ],
                onChanged: (v) {
                  for (final t in _targets) {
                    if (_keyOf(t) == v) {
                      setState(() => _target = t);
                      break;
                    }
                  }
                },
              ),
            if (_target != null && !_target!.isGlobal)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _target!.isRegion
                      ? 'گردش‌کار برای موسسهٔ «${_target!.label}» ساخته و فعال '
                            'می‌شود؛ پرونده‌های دامنهٔ این موسسه (بدون مرکز) به‌جای '
                            'مدیریت کل از همین گردش‌کار شروع می‌کنند.'
                      : 'گردش‌کار برای «${_target!.label}» ساخته و فعال می‌شود؛ '
                            'مرکزِ موردنظر به‌جای مدیریت کل از همین گردش‌کار ارث '
                            'می‌برد.',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11.5,
                    color: DialogKit.muted,
                  ),
                ),
              ),
          ],
          if (widget.workflows.isNotEmpty) ...[
            const SizedBox(height: 14),
            const KitFieldLabel('کپی از گردش‌کار موجود (اختیاری)'),
            const SizedBox(height: 6),
            AdminDropdown<String>(
              value: _copyFromId ?? '',
              items: [
                ('', '— از صفر بساز —'),
                for (final w in widget.workflows)
                  ('${w.id}', '${w.title} (${w.scopeLabel})'),
              ],
              onChanged: (v) => _copyFrom(v),
            ),
          ],
          const SizedBox(height: 16),
          const KitFieldLabel('ویژگی‌های این گردش‌کار'),
          const SizedBox(height: 6),
          for (final f in _ordered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: Text(
                      DialogKit.fa(f.defaultPosition),
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: DialogKit.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      f.title,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (f.isLocked)
                    const _MandatoryChip()
                  else
                    KitToggle(
                      value: _enabled[f.code] ?? true,
                      onChanged: (v) => setState(() => _enabled[f.code] = v),
                    ),
                ],
              ),
            ),
          if (_err.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _err,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بج «اجباری» — این ویژگی هیچ‌وقت از گردش‌کار بیرون نمی‌رود.
class _MandatoryChip extends StatelessWidget {
  const _MandatoryChip();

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

// ============================================================
// ✏️ ویرایش گردش‌کار (عنوان)
// ============================================================

Future<bool?> showWorkflowEditDialog(
  BuildContext context, {
  required WorkflowModel workflow,
  required int centerId,
  required int regionId,
}) {
  final formKey = GlobalKey<_WorkflowEditFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ویرایش گردش‌کار',
    subtitle: workflow.inUse
        ? 'این گردش‌کار در حال استفاده است؛ ویرایش، نسخهٔ تازه می‌سازد'
        : workflow.title,
    icon: Icons.edit_outlined,
    width: 540,
    height: 420,
    body: _WorkflowEditForm(
      key: formKey,
      busy: busy,
      workflow: workflow,
      centerId: centerId,
      regionId: regionId,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _WorkflowEditForm extends StatefulWidget {
  const _WorkflowEditForm({
    super.key,
    required this.busy,
    required this.workflow,
    required this.centerId,
    required this.regionId,
  });

  final ValueNotifier<bool> busy;
  final WorkflowModel workflow;
  final int centerId;
  final int regionId;

  @override
  State<_WorkflowEditForm> createState() => _WorkflowEditFormState();
}

class _WorkflowEditFormState extends State<_WorkflowEditForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.workflow.title);
  final WorkflowAdminService _service = WorkflowAdminService();

  String? _titleErr;
  String _err = '';

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleErr = 'عنوان گردش‌کار الزامی است');
      return;
    }
    widget.busy.value = true;
    setState(() {
      _err = '';
      _titleErr = null;
    });
    try {
      await _service.update(
        widget.workflow.id,
        title: title,
        // مراحل دست‌نخورده می‌روند؛ جانشین‌سازی کارِ بک‌اند است.
        steps: [for (final s in widget.workflow.steps) s.toPayload()],
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workflow;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _title,
            label: 'عنوان',
            icon: Icons.text_fields_rounded,
            required: true,
            errorText: _titleErr,
            onChanged: (_) {
              if (_titleErr != null) setState(() => _titleErr = null);
            },
          ),
          const SizedBox(height: 14),
          Text(
            'دامنه: ${w.scopeLabel} · ${DialogKit.fa(w.enabledCount)} مرحلهٔ '
            'فعال از ${DialogKit.fa(w.steps.length)}',
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              color: DialogKit.muted,
            ),
          ),
          if (w.inUse) ...[
            const SizedBox(height: 12),
            const KitNotice(
              title: 'نسخهٔ تازه ساخته می‌شود',
              message: 'این گردش‌کار توسط پرونده‌هایی استفاده شده است؛ پس از '
                  'ذخیره یک نسخهٔ تازه فعال می‌شود و پرونده‌های جاری همان مسیر '
                  'قبلی را تا پایان می‌روند.',
            ),
          ],
          if (_err.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _err,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
