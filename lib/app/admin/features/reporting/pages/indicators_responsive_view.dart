import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/dashboard_reports_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/dashboard_reports_workspace_view.dart';

/// Same rule as reception: narrow browser = dedicated mobile app UI.
class IndicatorsResponsiveView extends StatelessWidget {
  const IndicatorsResponsiveView({
    super.key,
    this.initialTab,
  });

  final String? initialTab;

  @override
  Widget build(BuildContext context) {
    if (appChromeModeOf(context)) {
      return DashboardReportsMobileView(initialTab: initialTab);
    }
    return DashboardReportsWorkspaceView(initialTab: initialTab);
  }
}
