import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_view.dart';

/// Narrow browser / native app → dedicated mobile app UI.
/// Wide desktop → full Taban desk dashboard.
class CenterDeskDashboardResponsiveView extends StatelessWidget {
  const CenterDeskDashboardResponsiveView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (appChromeModeOf(context)) {
      return CenterDeskDashboardMobileView(
        showBottomChrome: !embedded,
      );
    }
    return CenterDeskDashboardView(embedded: embedded);
  }
}
