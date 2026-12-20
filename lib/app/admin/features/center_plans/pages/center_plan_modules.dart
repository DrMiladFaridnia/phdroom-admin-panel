// Catalog + purpose groups for counseling-center SaaS plan modules.
// Keep codes aligned with CenterPlan.module_names API contract.

class CenterPlanModule {
  const CenterPlanModule(this.code, this.labelFa);
  final String code;
  final String labelFa;
}

class CenterPlanModuleGroup {
  const CenterPlanModuleGroup({
    required this.id,
    required this.titleFa,
    required this.iconName,
    required this.modules,
  });

  final String id;
  final String titleFa;
  /// Material icon name hint for UI (resolved in views).
  final String iconName;
  final List<CenterPlanModule> modules;
}

const kCenterPlanModuleGroups = <CenterPlanModuleGroup>[
  CenterPlanModuleGroup(
    id: 'reception',
    titleFa: 'پذیرش و نوبت',
    iconName: 'desk',
    modules: [
      CenterPlanModule('desk', 'میز پذیرش'),
      CenterPlanModule('booking', 'رزرو'),
      CenterPlanModule('scheduling', 'زمان‌بندی'),
      CenterPlanModule('service_sessions', 'جلسات خدمت'),
      CenterPlanModule('waitlist', 'صف انتظار'),
      CenterPlanModule('service_catalog', 'کاتالوگ خدمات'),
      CenterPlanModule('group_events', 'رویداد گروهی'),
    ],
  ),
  CenterPlanModuleGroup(
    id: 'clinical',
    titleFa: 'بالینی',
    iconName: 'clinical',
    modules: [
      CenterPlanModule('clinical_cases', 'پرونده بالینی'),
      CenterPlanModule('screening', 'غربالگری'),
      CenterPlanModule('assessments', 'ارزیابی'),
      CenterPlanModule('form_builder', 'فرم‌ساز'),
      CenterPlanModule('care_plans', 'برنامه مراقبت'),
      CenterPlanModule('documents', 'اسناد'),
      CenterPlanModule('consent', 'رضایت‌نامه'),
    ],
  ),
  CenterPlanModuleGroup(
    id: 'comms',
    titleFa: 'ارتباط و پشتیبانی',
    iconName: 'comms',
    modules: [
      CenterPlanModule('notifications', 'پیام‌رسانی'),
      CenterPlanModule('secure_messaging', 'پیام امن'),
      CenterPlanModule('online_meetings', 'جلسات آنلاین'),
      CenterPlanModule('referrals', 'ارجاع'),
      CenterPlanModule('resources', 'منابع'),
    ],
  ),
  CenterPlanModuleGroup(
    id: 'finance',
    titleFa: 'مالی',
    iconName: 'finance',
    modules: [
      CenterPlanModule('accounting', 'حسابداری'),
    ],
  ),
  CenterPlanModuleGroup(
    id: 'ops',
    titleFa: 'گزارش و تنظیمات',
    iconName: 'ops',
    modules: [
      CenterPlanModule('reporting', 'گزارش‌گیری'),
      CenterPlanModule('integrations', 'یکپارچه‌سازی‌ها'),
      CenterPlanModule('resource_sharing', 'اشتراک منابع'),
      CenterPlanModule('center_plans', 'پلن مرکز'),
    ],
  ),
];

/// Flat list — same codes/labels as historically used by plan dialogs.
final kCenterPlanModuleOptions = <(String, String)>[
  for (final g in kCenterPlanModuleGroups)
    for (final m in g.modules) (m.code, m.labelFa),
];

String centerPlanModuleLabel(String code) {
  for (final g in kCenterPlanModuleGroups) {
    for (final m in g.modules) {
      if (m.code == code) return m.labelFa;
    }
  }
  const fallback = {
    'billing': 'صورتحساب',
  };
  return fallback[code] ?? code;
}

List<CenterPlanModuleGroup> centerPlanGroupsFor(Iterable<String> codes) {
  final set = codes.toSet();
  return [
    for (final g in kCenterPlanModuleGroups)
      if (g.modules.any((m) => set.contains(m.code))) g,
  ];
}

int centerPlanModuleTotalCount() => kCenterPlanModuleOptions.length;
