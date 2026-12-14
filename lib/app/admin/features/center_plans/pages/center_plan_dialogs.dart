import 'package:center_plans/center_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules.dart';

export 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules.dart' show kCenterPlanModuleOptions;

const _durationChoices = <int>[30, 90, 180, 365];

class _PlanPreset {
  const _PlanPreset({
    required this.id,
    required this.label,
    required this.durationDays,
    required this.modules,
    this.maxCounselors,
    this.maxBranches,
    this.monthlySessionQuota,
    this.documentStorageQuotaMb,
  });

  final String id;
  final String label;
  final int durationDays;
  final Set<String> modules;
  final int? maxCounselors;
  final int? maxBranches;
  final int? monthlySessionQuota;
  final int? documentStorageQuotaMb;
}

final _presets = <_PlanPreset>[
  _PlanPreset(
    id: 'basic',
    label: 'پایه',
    durationDays: 30,
    modules: {
      'desk',
      'booking',
      'scheduling',
      'service_sessions',
      'clinical_cases',
      'notifications',
      'reporting',
      'center_plans',
    },
    maxCounselors: 5,
    maxBranches: 1,
    monthlySessionQuota: 100,
    documentStorageQuotaMb: 512,
  ),
  _PlanPreset(
    id: 'pro',
    label: 'حرفه‌ای',
    durationDays: 90,
    modules: {
      'desk',
      'booking',
      'scheduling',
      'service_sessions',
      'waitlist',
      'service_catalog',
      'clinical_cases',
      'screening',
      'assessments',
      'form_builder',
      'documents',
      'consent',
      'notifications',
      'online_meetings',
      'accounting',
      'reporting',
      'center_plans',
    },
    maxCounselors: 15,
    maxBranches: 3,
    monthlySessionQuota: 400,
    documentStorageQuotaMb: 2048,
  ),
  _PlanPreset(
    id: 'full',
    label: 'کامل',
    durationDays: 365,
    modules: {
      for (final opt in kCenterPlanModuleOptions) opt.$1,
    },
  ),
];

Future<Map<String, dynamic>?> showCenterPlanFormDialog(
  BuildContext context, {
  CenterPlanData? initial,
  bool duplicate = false,
}) {
  final formKey = GlobalKey<_CenterPlanFormBodyState>();
  final busy = ValueNotifier<bool>(false);
  final isCreate = initial == null || duplicate;
  final title = duplicate
      ? 'کپی پلن مرکز'
      : (initial == null ? CenterPlansStrings.createPlan : 'ویرایش پلن مرکز');
  return showAdminDialog<Map<String, dynamic>>(
    context,
    title: title,
    subtitle: duplicate
        ? '${initial?.name ?? ''} — پیش‌نویس جدید'
        : initial?.name,
    icon: Icons.workspace_premium_outlined,
    width: 720,
    height: 720,
    body: _CenterPlanFormBody(
      key: formKey,
      initial: initial,
      duplicate: duplicate,
      busy: busy,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: isCreate ? 'ایجاد پلن' : 'ذخیره تغییرات',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CenterPlanFormBody extends StatefulWidget {
  const _CenterPlanFormBody({
    super.key,
    this.initial,
    this.duplicate = false,
    required this.busy,
  });

  final CenterPlanData? initial;
  final bool duplicate;
  final ValueNotifier<bool> busy;

  @override
  State<_CenterPlanFormBody> createState() => _CenterPlanFormBodyState();
}

class _CenterPlanFormBodyState extends State<_CenterPlanFormBody> {
  late final TextEditingController _name;
  late final TextEditingController _duration;
  late final TextEditingController _counselors;
  late final TextEditingController _branches;
  late final TextEditingController _sessions;
  late final TextEditingController _storage;

  late bool _unlimitedCounselors;
  late bool _unlimitedBranches;
  late bool _unlimitedSessions;
  late bool _unlimitedStorage;
  late String _status;
  late final Set<String> _modules;
  String? _nameErr;
  String? _durationErr;
  String? _quotaErr;
  String? _modulesErr;
  String? _presetHint;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    final dup = widget.duplicate;
    final baseName = i?.name ?? '';
    _name = TextEditingController(
      text: dup
          ? (baseName.isEmpty ? '' : '$baseName (کپی)')
          : baseName,
    );
    _duration = TextEditingController(text: '${i?.durationDays ?? 30}');
    _unlimitedCounselors = i?.maxCounselors == null;
    _unlimitedBranches = i?.maxBranches == null;
    _unlimitedSessions = i?.monthlySessionQuota == null;
    _unlimitedStorage = i?.documentStorageQuotaMb == null;
    _counselors = TextEditingController(
      text: i?.maxCounselors == null ? '5' : '${i!.maxCounselors}',
    );
    _branches = TextEditingController(
      text: i?.maxBranches == null ? '1' : '${i!.maxBranches}',
    );
    _sessions = TextEditingController(
      text: i?.monthlySessionQuota == null
          ? '100'
          : '${i!.monthlySessionQuota}',
    );
    _storage = TextEditingController(
      text: i?.documentStorageQuotaMb == null
          ? '512'
          : '${i!.documentStorageQuotaMb}',
    );
    _status = i?.status ?? 'active';
    _modules = {...?(i?.moduleNames)};
  }

  @override
  void dispose() {
    _name.dispose();
    _duration.dispose();
    _counselors.dispose();
    _branches.dispose();
    _sessions.dispose();
    _storage.dispose();
    super.dispose();
  }

  int get _durationIndex {
    final d = int.tryParse(_duration.text.trim()) ?? 30;
    final i = _durationChoices.indexOf(d);
    return i < 0 ? 0 : i;
  }

  int get _statusIndex => _status == 'inactive' ? 1 : 0;

  int? _parsePositive(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  void _applyPreset(_PlanPreset preset) {
    setState(() {
      _presetHint = 'پیش‌فرض «${preset.label}» اعمال شد — می‌توانید تغییر دهید';
      if (_name.text.trim().isEmpty) {
        _name.text = 'پلن ${preset.label}';
      }
      _duration.text = '${preset.durationDays}';
      _modules
        ..clear()
        ..addAll(preset.modules);
      _unlimitedCounselors = preset.maxCounselors == null;
      _unlimitedBranches = preset.maxBranches == null;
      _unlimitedSessions = preset.monthlySessionQuota == null;
      _unlimitedStorage = preset.documentStorageQuotaMb == null;
      if (preset.maxCounselors != null) {
        _counselors.text = '${preset.maxCounselors}';
      }
      if (preset.maxBranches != null) {
        _branches.text = '${preset.maxBranches}';
      }
      if (preset.monthlySessionQuota != null) {
        _sessions.text = '${preset.monthlySessionQuota}';
      }
      if (preset.documentStorageQuotaMb != null) {
        _storage.text = '${preset.documentStorageQuotaMb}';
      }
      _nameErr = null;
      _durationErr = null;
      _quotaErr = null;
      _modulesErr = null;
    });
  }

  void _toggleGroup(CenterPlanModuleGroup group, bool enable) {
    setState(() {
      for (final m in group.modules) {
        if (enable) {
          _modules.add(m.code);
        } else {
          _modules.remove(m.code);
        }
      }
      _modulesErr = null;
      _presetHint = null;
    });
  }

  void _toggleModule(String code, bool enable) {
    setState(() {
      if (enable) {
        _modules.add(code);
      } else {
        _modules.remove(code);
      }
      _modulesErr = null;
      _presetHint = null;
    });
  }

  bool _validate() {
    String? nameErr;
    String? durationErr;
    String? quotaErr;
    String? modulesErr;

    final name = _name.text.trim();
    if (name.isEmpty) {
      nameErr = 'نام پلن را وارد کنید';
    }

    final duration = int.tryParse(_duration.text.trim()) ?? 0;
    if (duration < 1) {
      durationErr = 'مدت باید حداقل ۱ روز باشد';
    }

    if (_modules.isEmpty) {
      modulesErr = 'حداقل یک ماژول را انتخاب کنید';
    }

    for (final entry in [
      (!_unlimitedCounselors, _counselors.text, 'سقف مشاوران'),
      (!_unlimitedBranches, _branches.text, 'سقف شعب'),
      (!_unlimitedSessions, _sessions.text, 'سهمیه جلسات ماهانه'),
      (!_unlimitedStorage, _storage.text, 'فضای اسناد'),
    ]) {
      if (!entry.$1) continue;
      final n = _parsePositive(entry.$2);
      if (n == null || n < 1) {
        quotaErr = '${entry.$3} باید عدد مثبت باشد یا نامحدود شود';
        break;
      }
    }

    setState(() {
      _nameErr = nameErr;
      _durationErr = durationErr;
      _quotaErr = quotaErr;
      _modulesErr = modulesErr;
    });
    return nameErr == null &&
        durationErr == null &&
        quotaErr == null &&
        modulesErr == null;
  }

  void submit() {
    if (!_validate()) return;
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'duration_days': int.parse(_duration.text.trim()),
      'status': _status,
      'module_names': _modules.toList()..sort(),
      'max_counselors':
          _unlimitedCounselors ? null : _parsePositive(_counselors.text),
      'max_branches':
          _unlimitedBranches ? null : _parsePositive(_branches.text),
      'monthly_session_quota':
          _unlimitedSessions ? null : _parsePositive(_sessions.text),
      'document_storage_quota_mb':
          _unlimitedStorage ? null : _parsePositive(_storage.text),
    };
    Navigator.of(context, rootNavigator: true).pop(body);
  }

  IconData _groupIcon(String name) {
    switch (name) {
      case 'desk':
        return Icons.desk_outlined;
      case 'clinical':
        return Icons.medical_services_outlined;
      case 'comms':
        return Icons.forum_outlined;
      case 'finance':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.tune_outlined;
    }
  }

  Widget _quotaRow({
    required String label,
    required String unitHint,
    required bool unlimited,
    required ValueChanged<bool> onUnlimited,
    required TextEditingController controller,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w700,
                    context.onSurface,
                  ),
                ),
              ),
              Text(
                'نامحدود',
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w600,
                  AdminTokens.muted,
                ),
              ),
              const SizedBox(width: 8),
              KitToggle(
                value: unlimited,
                onChanged: (v) {
                  onUnlimited(v);
                  setState(() => _quotaErr = null);
                },
              ),
            ],
          ),
          if (!unlimited) ...[
            const SizedBox(height: 10),
            KitTextField(
              controller: controller,
              label: unitHint,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) {
                if (_quotaErr != null) setState(() => _quotaErr = null);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _moduleGroupCard(CenterPlanModuleGroup group) {
    final selectedCount =
        group.modules.where((m) => _modules.contains(m.code)).length;
    final allOn = selectedCount == group.modules.length;
    final noneOn = selectedCount == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(
          color: allOn
              ? context.primary.withValues(alpha: 0.35)
              : context.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(_groupIcon(group.iconName), size: 18, color: context.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.titleFa,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w800,
                    context.onSurface,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AdminTokens.bluePale,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${CommerceFormat.qty(selectedCount)} / ${CommerceFormat.qty(group.modules.length)}',
                  style: AdminText.ts(
                    11,
                    FontWeight.w700,
                    AdminTokens.blue,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              KitToggle(
                value: allOn,
                onChanged: (v) => _toggleGroup(group, v),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final m in group.modules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      m.labelFa,
                      style: AdminText.ts(
                        13,
                        FontWeight.w600,
                        context.onSurface,
                      ),
                    ),
                  ),
                  KitToggle(
                    value: _modules.contains(m.code),
                    onChanged: (v) => _toggleModule(m.code, v),
                  ),
                ],
              ),
            ),
          if (noneOn)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'هیچ ماژولی از این گروه فعال نیست',
                style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stickySummary() {
    final duration = int.tryParse(_duration.text.trim()) ?? 0;
    final name = _name.text.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: context.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              [
                name.isEmpty ? 'بدون نام' : name,
                duration > 0
                    ? '${CommerceFormat.qty(duration)} روز'
                    : 'مدت نامشخص',
                '${CommerceFormat.qty(_modules.length)} ماژول',
                CenterPlansStrings.planStatusLabel(_status),
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w700,
                AdminTokens.muted,
              ),
            ),
          ),
        ],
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
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Presets
                Text(
                  'شروع سریع (فقط پیش‌پر کردن)',
                  style: AdminText.ts(
                    AdminText.caption,
                    FontWeight.w700,
                    AdminTokens.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < _presets.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _applyPreset(_presets[i]),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: context.outlineVariant),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AdminTokens.radiusSm),
                            ),
                          ),
                          child: Text(
                            _presets[i].label,
                            style: AdminText.ts(
                              AdminText.caption,
                              FontWeight.w800,
                              context.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_presetHint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _presetHint!,
                    style: AdminText.ts(
                      12,
                      FontWeight.w600,
                      AdminTokens.blue,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Section 1 — basics
                KitSectionCard(
                  icon: Icons.badge_outlined,
                  title: 'نام، مدت و وضعیت',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KitTextField(
                          controller: _name,
                          label: 'نام پلن',
                          hint: 'مثلاً پلن پایه مشاوره',
                          required: true,
                          errorText: _nameErr,
                          onChanged: (_) {
                            if (_nameErr != null) {
                              setState(() => _nameErr = null);
                            } else {
                              setState(() {});
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        const KitFieldLabel('مدت اشتراک', required: true),
                        const SizedBox(height: 6),
                        AdminChoiceGroup(
                          value: _durationIndex,
                          onSelected: (i) {
                            setState(() {
                              _duration.text = '${_durationChoices[i]}';
                              _durationErr = null;
                              _presetHint = null;
                            });
                          },
                          options: [
                            for (final d in _durationChoices)
                              AdminChoice(
                                label: '${CommerceFormat.qty(d)} روز',
                                icon: Icons.schedule_outlined,
                              ),
                          ],
                        ),
                        if (_durationErr != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _durationErr!,
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12,
                              color: DialogKit.required,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        const KitFieldLabel('وضعیت'),
                        const SizedBox(height: 6),
                        AdminChoiceGroup(
                          value: _statusIndex,
                          onSelected: (i) => setState(() {
                            _status = i == 0 ? 'active' : 'inactive';
                          }),
                          options: const [
                            AdminChoice(
                              label: CenterPlansStrings.statusActive,
                              icon: Icons.check_circle_outline,
                              tint: AdminTokens.green,
                              tintPale: AdminTokens.greenPale,
                            ),
                            AdminChoice(
                              label: CenterPlansStrings.statusInactive,
                              icon: Icons.pause_circle_outline,
                              tint: AdminTokens.muted,
                              tintPale: AdminTokens.border,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Section 2 — modules
                KitSectionCard(
                  icon: Icons.extension_outlined,
                  title:
                      'ماژول‌ها · ${CommerceFormat.qty(_modules.length)} از ${CommerceFormat.qty(centerPlanModuleTotalCount())}',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final g in kCenterPlanModuleGroups)
                          _moduleGroupCard(g),
                        if (_modulesErr != null)
                          Text(
                            _modulesErr!,
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12,
                              color: DialogKit.required,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Section 3 — quotas
                KitSectionCard(
                  icon: Icons.speed_outlined,
                  title: 'سقف‌ها',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'برای هر سقف می‌توانید «نامحدود» را روشن کنید؛ در غیر این صورت عدد مثبت وارد کنید.',
                          style: AdminText.ts(
                            12,
                            FontWeight.w500,
                            AdminTokens.muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _quotaRow(
                          label: 'حداکثر مشاوران',
                          unitHint: 'تعداد مشاور',
                          unlimited: _unlimitedCounselors,
                          onUnlimited: (v) =>
                              setState(() => _unlimitedCounselors = v),
                          controller: _counselors,
                        ),
                        _quotaRow(
                          label: 'حداکثر شعب',
                          unitHint: 'تعداد شعبه',
                          unlimited: _unlimitedBranches,
                          onUnlimited: (v) =>
                              setState(() => _unlimitedBranches = v),
                          controller: _branches,
                        ),
                        _quotaRow(
                          label: 'سهمیه جلسات ماهانه',
                          unitHint: 'جلسه در ماه',
                          unlimited: _unlimitedSessions,
                          onUnlimited: (v) =>
                              setState(() => _unlimitedSessions = v),
                          controller: _sessions,
                        ),
                        _quotaRow(
                          label: 'فضای اسناد',
                          unitHint: 'مگابایت',
                          unlimited: _unlimitedStorage,
                          onUnlimited: (v) =>
                              setState(() => _unlimitedStorage = v),
                          controller: _storage,
                        ),
                        if (_quotaErr != null)
                          Text(
                            _quotaErr!,
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12,
                              color: DialogKit.required,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _stickySummary(),
      ],
    );
  }
}
