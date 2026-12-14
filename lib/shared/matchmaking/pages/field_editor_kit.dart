// lib/app/pages/matchmaking/widgets/field_editor_kit.dart
//
// 📌 کیت ویرایش فیلدها — استخراج‌شده از case_detail_mobile_view
// (دیالوگ‌های سبک پریویو + نگاشت _FieldSpec)
// در تب‌های «مشخصات/اولویت‌ها/مقایسه مشخصات و اولویت‌ها» و صفحات سخت‌گیری
// استفاده می‌شود تا ساختار ویرایش یکدست باشد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';

// ============================================================
// 📌 هلپرهای دریافت/یافتن اولویت متقاضی
// ============================================================

/// دریافت خام داده‌های اولویت متقاضی
/// (کارمند: customers/admin-priority/ با customer_id — خود متقاضی: customers/priority/)
Future<Map<String, dynamic>> fetchAdminPriorityRaw(
  int customerId, {
  bool ownCustomer = false,
}) async {
  try {
    final api = ApiClient();
    final resp = ownCustomer
        ? await api.dio.get('/customers/priority/')
        : await api.dio.get(
            '/customers/admin-priority/',
            queryParameters: {'customer_id': customerId},
          );
    final data = resp.data;
    if (data is Map && data['success'] == true) {
      final d = data['data'];
      return d is Map<String, dynamic> ? d : {};
    }
  } catch (_) {}
  return {};
}

/// یافتن گروه PriorityData متناظر با کلید معیار (مثل age_diff → گروه قد)
PriorityGroup? findPriorityGroupForKey(String? key) {  if (key == null) return null;
  const map = <String, String>{
    'age_diff': 'age_diff',
    'religion': 'religion_acceptable',
    'hijab': 'hijab_acceptable',
    'spouse_history': 'spouse_history',
    'spouse_location': 'spouse_location',
    'education_min': 'education_min',
    'education_hawza': 'education_hawza_accept',
    'spouse_employment': 'spouse_employment',
    'job_not_acceptable': 'job_not_acceptable',
    'job_shift': 'job_shift_acceptable',
    'job_hours': 'job_hours_acceptable',
    'job_gender': 'job_gender_acceptable',
    'income': 'income',
    'housing': 'housing_owner',
    'car': 'car_owner',
    'height': 'height',
    'weight': 'weight',
    'skin': 'skin_acceptable',
    'eye': 'eye_acceptable',
    'beauty': 'beauty_not_done',
    'religiosity': 'religiosity_preferred',
    'prayer': 'prayer_preferred',
    'fasting': 'fasting_preferred',
    'khoms': 'khoms_preferred',
    'ceremonies': 'ceremonies_preferred',
    'makeup': 'makeup_acceptable',
    'sex_attitude': 'sex_attitude_preferred',
    'sex_family': 'sex_family_preferred',
    'music': 'music_acceptable',
    'velayat': 'velayat_preferred',
    'political': 'political_acceptable',
    'political_events': 'political_events_acceptable',
    'disability': 'disability_preferred',
    'fertility': 'fertility_preferred',
    'substance': 'substance_acceptable',
    'social_media': 'social_media_acceptable',
    'travel': 'travel_preferred',
    'ethnicity': 'ethnicity_not_acceptable',
    'family_religious': 'family_religious_preferred',
    'family_divorce': 'family_divorce_acceptable',
    'family_substance': 'family_substance_acceptable',
    'family_wealth': 'family_wealth_preferred',
    'family_size': 'family_size_preferred',
  };
  final field = map[key] ?? '${key}_acceptable';
  for (final g in PriorityData.allGroups) {
    if (g.field == field) return g;
  }
  return null;
}

/// ذخیره فیلدهای اولویت متقاضی (customers/admin-priority/)
Future<void> patchAdminPriorityFields(
  int customerId,
  Map<String, dynamic> fields,
) async {
  final api = ApiClient();
  fields['customer_id'] = customerId;
  await api.dio.patch('/customers/admin-priority/', data: fields);
}

// ============================================================
// 📌 مشخصات یک فیلد قابل ویرایش
// ============================================================

class FieldSpec {
  final String key;
  final String label;
  final String type; // select | multi | textarea | importance | range | number | text
  final String endpoint; // mediator | counselor | clinical | psychiatrist | profile | priority
  final List<(String, String)> options;
  final String? minKey;
  final String? maxKey;
  final String? numberKey;
  final String? importanceKey;
  final IconData? icon;
  final bool isOwnCase;
  final int? customerId;

  const FieldSpec({
    required this.key,
    required this.label,
    required this.type,
    required this.endpoint,
    this.options = const [],
    this.minKey,
    this.maxKey,
    this.numberKey,
    this.importanceKey,
    this.icon,
    this.isOwnCase = false,
    this.customerId,
  });
}

// ============================================================
// 📌 نگاشت فیلد ← فیلد اهمیت
// ============================================================

const Map<String, String> kImportanceFieldMap = {
  'age_diff': 'age_diff_importance', 'spouse_history': 'spouse_history_importance',
  'spouse_location': 'spouse_location_importance', 'education_min': 'education_min_importance',
  'education_hawza_accept': 'education_hawza_importance', 'spouse_employment': 'spouse_employment_importance',
  'job_not_acceptable': 'job_not_acceptable_importance', 'job_location_acceptable': 'job_location_importance',
  'job_shift_acceptable': 'job_shift_importance', 'job_hours_acceptable': 'job_hours_importance',
  'job_gender_acceptable': 'job_gender_importance', 'income': 'income_importance',
  'housing_owner': 'housing_importance', 'car_owner': 'car_importance',
  'height': 'height_importance', 'weight': 'weight_importance',
  'skin_acceptable': 'skin_importance', 'hair_acceptable': 'hair_importance',
  'eye_acceptable': 'eye_importance', 'religion_acceptable': 'religion_importance',
  'beauty_not_done': 'beauty_importance', 'ethnicity_not_acceptable': 'ethnicity_importance',
  'family_size_preferred': 'family_size_importance',
  'religiosity_preferred': 'religiosity_importance', 'prayer_preferred': 'prayer_importance',
  'fasting_preferred': 'fasting_importance', 'khoms_preferred': 'khoms_importance',
  'ceremonies_preferred': 'ceremonies_importance', 'hijab_acceptable': 'hijab_importance',
  'makeup_acceptable': 'makeup_importance', 'sex_attitude_preferred': 'sex_attitude_importance',
  'sex_family_preferred': 'sex_family_importance', 'music_acceptable': 'music_importance',
  'velayat_preferred': 'velayat_importance', 'political_acceptable': 'political_importance',
  'political_events_acceptable': 'political_events_importance', 'disability_preferred': 'disability_importance',
  'fertility_preferred': 'fertility_importance', 'substance_acceptable': 'substance_importance',
  'social_media_acceptable': 'social_media_importance', 'travel_preferred': 'travel_importance',
  'family_religious_preferred': 'family_religious_importance', 'family_divorce_acceptable': 'family_divorce_importance',
  'family_substance_acceptable': 'family_substance_importance', 'family_wealth_preferred': 'family_wealth_importance',
};

String importanceFieldOf(String field) =>
    kImportanceFieldMap[field] ?? '${field}_importance';

/// ترتیب نمایش سطوح اهمیت
const List<String> kPriorityLevelOrder = [
  PriorityImportance.redline,
  PriorityImportance.important,
  PriorityImportance.moderate,
  PriorityImportance.low,
  PriorityImportance.noMatter,
];

/// رنگ سطح اهمیت
Color priorityLevelColor(BuildContext context, String level) {
  final p = context.palette;
  switch (level) {
    case PriorityImportance.redline:
      return p.error;
    case PriorityImportance.important:
      return const Color(0xFFF0A232);
    case PriorityImportance.moderate:
      return const Color(0xFF3B82F6);
    case PriorityImportance.noMatter:
      return p.onSurfaceVariant;
    default:
      return p.primary500;
  }
}

// ============================================================
// 📌 ساخت FieldSpec از گروه اولویت
// ============================================================

FieldSpec prioritySpecForGroup(
  PriorityGroup g, {
  required Map<String, dynamic> extra,
  required bool isOwnCase,
  int? customerId,
}) {
  final type = switch (g.type) {
    'range' => 'range',
    'number' => 'number',
    'multi' => 'multi',
    _ => 'select',
  };
  return FieldSpec(
    key: g.field,
    label: g.title,
    type: type,
    endpoint: 'priority',
    options: g.options.map((o) => (o.id, o.title)).toList(),
    minKey: '${g.field}_min',
    maxKey: '${g.field}_max',
    numberKey: '${g.field}_min',
    importanceKey: importanceFieldOf(g.field),
    icon: g.icon,
    isOwnCase: isOwnCase,
    customerId: customerId,
  );
}

/// FieldSpec فقط برای ویرایش سطح اهمیت یک گروه
FieldSpec importanceSpecForGroup(
  PriorityGroup g, {
  required bool isOwnCase,
  int? customerId,
}) {
  return FieldSpec(
    key: g.field,
    label: 'اهمیت ${g.title}',
    type: 'importance',
    endpoint: 'priority',
    importanceKey: importanceFieldOf(g.field),
    icon: Icons.flag_rounded,
    isOwnCase: isOwnCase,
    customerId: customerId,
  );
}

/// FieldSpec اهمیت با کلید خام معیار — fallback وقتی گروه PriorityData پیدا نشد
/// (در بک‌اند اهمیت همه معیارها با پسوند «_importance» ذخیره می‌شود)
FieldSpec importanceSpecForKey(
  String key,
  String title, {
  int? customerId,
  bool isOwnCase = false,
}) {
  return FieldSpec(
    key: key,
    label: 'اهمیت $title',
    type: 'importance',
    endpoint: 'priority',
    importanceKey: key.endsWith('_importance') ? key : '${key}_importance',
    icon: Icons.flag_rounded,
    isOwnCase: isOwnCase,
    customerId: customerId,
  );
}

/// مقدار خام فعلی یک فیلد اولویت (برای باز کردن دیالوگ)
String currentPriorityValueOf(Map<String, dynamic> extra, FieldSpec s) {
  if (s.endpoint == 'priority' && (s.type == 'range' || s.type == 'number')) {
    final a = extra[s.minKey];
    final b = extra[s.maxKey];
    return '${a is num ? a : ''}|${b is num ? b : ''}';
  }
  final v = s.type == 'importance' ? extra[s.importanceKey] : extra[s.key];
  if (v is List) return v.map((e) => e.toString()).join(',');
  return v?.toString() ?? '';
}

// ============================================================
// 📌 ورودی اصلی: باز کردن ادیتور بر اساس نوع فیلد
// ============================================================

Future<void> openFieldSpecEditor(
  BuildContext context,
  FieldSpec s,
  Map<String, dynamic> currentExtra,
  VoidCallback onSaved,
) async {
  final current = currentPriorityValueOf(currentExtra, s);
  switch (s.type) {
    case 'select':
      await _pickOption(context, s, current, onSaved);
    case 'multi':
      await _pickMulti(context, s, current, onSaved);
    case 'importance':
      await _pickImportance(context, s, currentExtra, onSaved);
    case 'range':
      await _editRange(context, s, current, onSaved);
    case 'number':
      await _editNumber(context, s, current, onSaved);
    case 'textarea':
      await _editText(context, s, current, onSaved, multiline: true);
    default:
      await _editText(context, s, current, onSaved);
  }
}

// ============================================================
// 📌 دیالوگ‌های هر نوع
// ============================================================

Future<void> _pickOption(
  BuildContext context,
  FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => PreviewEditDialog(
      icon: s.icon ?? Icons.rule_rounded,
      title: s.label,
      child: Column(
        children: [
          for (final (id, label) in s.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PreviewOptionRow(
                label: label,
                selected: id == current,
                onTap: () => Navigator.pop(context, id),
              ),
            ),
        ],
      ),
    ),
  );
  if (chosen != null) {
    if (!context.mounted) return;
    await _patchPriority(context, s, {s.key: chosen}, onSaved);
  }
}

Future<void> _pickMulti(
  BuildContext context,
  FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final selected = <String>{...current.split(',').where((e) => e.isNotEmpty)};
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => PreviewEditDialog(
        icon: s.icon ?? Icons.rule_rounded,
        title: s.label,
        actions: [
          PreviewDialogActions(
            onCancel: () => Navigator.pop(context, false),
            onSave: () => Navigator.pop(context, true),
          ),
        ],
        child: Column(
          children: [
            for (final (id, label) in s.options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PreviewMultiRow(
                  label: label,
                  selected: selected.contains(id),
                  onChanged: (v) => setState(() {
                    if (v) {
                      selected.add(id);
                    } else {
                      selected.remove(id);
                    }
                  }),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchPriority(context, s, {s.key: selected.toList()}, onSaved);
  }
}

Future<void> _pickImportance(
  BuildContext context,
  FieldSpec s,
  Map<String, dynamic> currentExtra,
  VoidCallback onSaved,
) async {
  final v = currentExtra[s.importanceKey];
  final currentKey = (v == null ||
          v.toString().trim().isEmpty ||
          v.toString() == 'None')
      ? PriorityImportance.noMatter
      : v.toString();
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => PreviewEditDialog(
      icon: Icons.flag_rounded,
      title: s.label,
      child: Column(
        children: [
          for (final level in kPriorityLevelOrder
              .where((l) => l != PriorityImportance.noMatter))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PreviewImportanceRow(
                level: level,
                selected: level == currentKey,
                onTap: () => Navigator.pop(context, level),
              ),
            ),
        ],
      ),
    ),
  );
  if (chosen != null) {
    if (!context.mounted) return;
    await _patchPriority(context, s, {s.importanceKey!: chosen}, onSaved);
  }
}

Future<void> _editRange(
  BuildContext context,
  FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final parts = current.split('|');
  final minC = TextEditingController(text: parts.isNotEmpty ? parts[0] : '');
  final maxC = TextEditingController(text: parts.length > 1 ? parts[1] : '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => PreviewEditDialog(
      icon: s.icon ?? Icons.rule_rounded,
      title: s.label,
      actions: [
        PreviewDialogActions(
          onCancel: () => Navigator.pop(context, false),
          onSave: () => Navigator.pop(context, true),
        ),
      ],
      child: Row(
        children: [
          Expanded(
            child: PreviewTextField(controller: minC, label: 'حداقل', number: true),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PreviewTextField(controller: maxC, label: 'حداکثر', number: true),
          ),
        ],
      ),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchPriority(context, s, {
      s.minKey!: int.tryParse(minC.text.trim()) ?? -1,
      s.maxKey!: int.tryParse(maxC.text.trim()) ?? -1,
    }, onSaved);
  }
}

Future<void> _editNumber(
  BuildContext context,
  FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final c = TextEditingController(text: current);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => PreviewEditDialog(
      icon: s.icon ?? Icons.rule_rounded,
      title: s.label,
      actions: [
        PreviewDialogActions(
          onCancel: () => Navigator.pop(context, false),
          onSave: () => Navigator.pop(context, true),
        ),
      ],
      child: PreviewTextField(controller: c, number: true),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchPriority(context, s, {
      s.key: int.tryParse(c.text.trim()) ?? -1,
    }, onSaved);
  }
}

Future<void> _editText(
  BuildContext context,
  FieldSpec s,
  String current,
  VoidCallback onSaved, {
  bool multiline = false,
}) async {
  final c = TextEditingController(text: current == '|' ? '' : current);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => PreviewEditDialog(
      icon: s.icon ?? Icons.rule_rounded,
      title: s.label,
      actions: [
        PreviewDialogActions(
          onCancel: () => Navigator.pop(context, false),
          onSave: () => Navigator.pop(context, true),
        ),
      ],
      child: PreviewTextField(controller: c, multiline: multiline),
    ),
  );
  if (ok == true) {
    final v = c.text.trim();
    if (!context.mounted) return;
    await _patchPriority(context, s, {s.key: v.isEmpty ? 'None' : v}, onSaved);
  }
}

/// ذخیره در بک‌اند (اولویت متقاضی) و فراخوانی بازخوانی
Future<void> _patchPriority(
  BuildContext context,
  FieldSpec s,
  Map<String, dynamic> payload,
  VoidCallback onSaved,
) async {
  try {
    final api = ApiClient();
    final String path;
    final Map<String, dynamic> body;
    if (s.isOwnCase) {
      path = 'customers/priority/';
      body = payload;
    } else {
      path = 'customers/admin-priority/';
      body = {...payload, 'customer_id': s.customerId};
    }
    await api.dio.patch(path, data: body);
    if (context.mounted) ToastService().showSuccessGlobal('ذخیره شد');
    onSaved();
  } catch (e) {
    if (context.mounted) ToastService().showErrorGlobal('خطا در ذخیره‌سازی');
  }
}

// ============================================================
// 🪟 دیالوگ‌های سبک پریویو (استخراج‌شده از case_detail_mobile)
// ============================================================

/// چیدمان مشترک دیالوگ‌های ویرایش — روی شل مشترک کیت (KitModal).
class PreviewEditDialog extends StatelessWidget {
  const PreviewEditDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.actions,
  });
  final IconData icon;
  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return KitModal(
      title: title,
      headerLeading: KitLeadingIcon(icon: icon),
      titleFontSize: 18,
      width: 480,
      height: 600,
      onClose: () => Navigator.pop(context),
      body: SingleChildScrollView(child: child),
      footer: actions != null
          ? Row(mainAxisAlignment: MainAxisAlignment.end, children: actions!)
          : const SizedBox.shrink(),
    );
  }
}

/// دکمه‌های انصراف/ذخیره مشترک — هم‌سان با کیت دیالوگ.
class PreviewDialogActions extends StatelessWidget {
  const PreviewDialogActions({
    super.key,
    required this.onCancel,
    required this.onSave,
  });
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        KitSecondaryButton(
          label: 'انصراف',
          width: 0,
          onPressed: onCancel,
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'ذخیره',
          width: 0,
          onPressed: onSave,
        ),
      ],
    );
  }
}

/// ردیف انتخاب تک‌انتخابی
class PreviewOptionRow extends StatelessWidget {
  const PreviewOptionRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? p.primary500.withValues(alpha: 0.1)
              : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.primary500 : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: p.primary500),
          ],
        ),
      ),
    );
  }
}

/// ردیف انتخاب چندگزینه‌ای
class PreviewMultiRow extends StatelessWidget {
  const PreviewMultiRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => onChanged(!selected),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: selected
              ? p.primary500.withValues(alpha: 0.1)
              : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.primary500 : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            Checkbox(
              value: selected,
              activeColor: p.primary500,
              visualDensity: VisualDensity.compact,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ],
        ),
      ),
    );
  }
}

/// ردیف انتخاب سطح اهمیت
class PreviewImportanceRow extends StatelessWidget {
  const PreviewImportanceRow({
    super.key,
    required this.level,
    required this.selected,
    required this.onTap,
  });
  final String level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = priorityLevelColor(context, level);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                PriorityImportance.label(level),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}

/// فیلد متنی مشترک برای دیالوگ‌های ویرایش
class PreviewTextField extends StatelessWidget {
  const PreviewTextField({
    super.key,
    required this.controller,
    this.label,
    this.number = false,
    this.multiline = false,
  });
  final TextEditingController controller;
  final String? label;
  final bool number;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: multiline ? 5 : 1,
      autofocus: multiline,
      textAlign: multiline ? TextAlign.right : TextAlign.center,
      style: const TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: kitInputDecoration(
        context,
        hintText: label,
      ).copyWith(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
