// تب‌های فضای `/reporting/indicators` — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reporting/reporting.dart';

enum ReportingOpsTabId {
  today,
  reports,
}

class ReportingOpsTabSpec {
  const ReportingOpsTabSpec({
    required this.id,
    required this.query,
    required this.label,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final ReportingOpsTabId id;
  final String query;
  final String label;
  final IconData icon;
  final List<String> viewCodes;
  final List<String> manageCodes;
}

const reportingOpsTabSpecs = <ReportingOpsTabSpec>[
  ReportingOpsTabSpec(
    id: ReportingOpsTabId.today,
    query: 'today',
    label: 'پیشخوان امروز',
    icon: Icons.dashboard_customize_outlined,
    viewCodes: [DeskActions.view, DeskActions.operate],
    manageCodes: [DeskActions.operate],
  ),
  ReportingOpsTabSpec(
    id: ReportingOpsTabId.reports,
    query: 'reports',
    label: 'گزارش‌های مدیریتی',
    icon: Icons.insights_outlined,
    viewCodes: [ReportingActions.view, ReportingActions.export],
    manageCodes: [ReportingActions.export],
  ),
];

List<ReportingOpsTabSpec> visibleReportingOpsTabs(WidgetRef ref) {
  return [
    for (final tab in reportingOpsTabSpecs)
      if (ref.canAnyAction(tab.viewCodes)) tab,
  ];
}

ReportingOpsTabId reportingOpsTabIdForQuery(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'reports':
    case 'report':
    case 'management':
    case '1':
      return ReportingOpsTabId.reports;
    case 'today':
    case 'desk':
    case '0':
    default:
      return ReportingOpsTabId.today;
  }
}

int reportingOpsVisibleIndexFor(
  List<ReportingOpsTabSpec> visible,
  String? raw,
) {
  if (visible.isEmpty) return 0;
  final id = reportingOpsTabIdForQuery(raw);
  final i = visible.indexWhere((t) => t.id == id);
  return i < 0 ? 0 : i;
}
