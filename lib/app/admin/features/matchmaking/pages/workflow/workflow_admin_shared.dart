// lib/app/pages/matchmaking/views/workflow/workflow_admin_shared.dart
// برچسب‌های فارسی مشترک صفحات گردش‌کار. کلیدها و مقادیر تنظیمات از بک‌اند
// می‌آیند؛ کلید یا مقدارِ تازه‌ای که برچسب ندارد همان‌طور خام نمایش داده
// می‌شود تا افزودن یک تنظیم در بک‌اند فرانت را نشکند.

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';

const Map<String, String> kWorkflowSettingLabels = {
  'information_display': 'نمایش اطلاعات',
  'allow_course': 'اجازهٔ دوره',
  'allow_test': 'اجازهٔ آزمون',
  'allow_clinical': 'اجازهٔ ارجاع بالینی',
  'allow_psychiatry': 'اجازهٔ روان‌پزشکی',
};

/// برچسب گزینه‌های choice که بک‌اند枚举 می‌کند.
const Map<String, String> kWorkflowChoiceLabels = {
  'FULL': 'کامل',
  'SUMMARY': 'خلاصه',
};

String workflowSettingLabel(String key) => kWorkflowSettingLabels[key] ?? key;

String workflowChoiceLabel(String value) =>
    kWorkflowChoiceLabels[value] ?? value;

String workflowBoolLabel(bool value) => value ? 'بله' : 'خیر';

/// خلاصهٔ Schema تنظیمات یک مرحله/ویژگی برای ستون جدول.
/// [values] مقادیر ذخیره‌شده؛ اگر کلیدی در آن نبود، پیش‌فرضِ خود Schema
/// (که بک‌اند همراه `settings_schema` می‌فرستد) خوانده می‌شود.
String workflowSettingsText(
  List<WorkflowSettingField> schema,
  Map<String, dynamic> values,
) {
  if (schema.isEmpty) return '—';
  return [
    for (final s in schema)
      s.isBool
          ? '${workflowSettingLabel(s.key)}: '
              '${workflowBoolLabel((values[s.key] ?? s.value) == true)}'
          : '${workflowSettingLabel(s.key)}: '
              '${workflowChoiceLabel('${values[s.key] ?? s.value ?? '—'}')}',
  ].join('، ');
}
