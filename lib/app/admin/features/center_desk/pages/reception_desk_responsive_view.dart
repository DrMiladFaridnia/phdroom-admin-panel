import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_workspace_view.dart';

class ReceptionDeskResponsiveView extends StatelessWidget {
  const ReceptionDeskResponsiveView({
    super.key,
    this.initialTab,
  });

  /// `today` | `waitlist` | `triage` or `0` | `1` | `2`.
  final String? initialTab;

  @override
  Widget build(BuildContext context) {
    // Same threshold as app chrome: narrow browser = dedicated mobile app UI,
    // not a squeezed desktop dashboard.
    if (appChromeModeOf(context)) {
      return ReceptionDeskMobileView(initialTab: initialTab);
    }
    return ReceptionWorkspaceView(initialTab: initialTab);
  }
}
