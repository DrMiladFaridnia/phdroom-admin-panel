import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clients_cases_workspace_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clients_cases_workspace_view.dart';

/// Switches at [kDashboardMinWidth] so narrow browser uses the dedicated
/// app layout — not a stacked/responsive shrink of the desktop split.
class ClientsCasesWorkspaceResponsiveView extends StatelessWidget {
  const ClientsCasesWorkspaceResponsiveView({
    super.key,
    this.initialClientId,
    this.initialCaseId,
  });

  final int? initialClientId;
  final int? initialCaseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < kDashboardMinWidth) {
          return ClientsCasesWorkspaceMobileView(
            initialClientId: initialClientId,
            initialCaseId: initialCaseId,
          );
        }
        return ClientsCasesWorkspaceView(
          initialClientId: initialClientId,
          initialCaseId: initialCaseId,
        );
      },
    );
  }
}
