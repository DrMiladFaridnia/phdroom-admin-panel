import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/organizations/pages/org_reports_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/organizations/pages/org_reports_view.dart';

class OrgReportsResponsiveView extends StatelessWidget {
  const OrgReportsResponsiveView({super.key, this.organizationId});

  final int? organizationId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return OrgReportsMobileView(organizationId: organizationId);
        }
        return OrgReportsView(organizationId: organizationId);
      },
    );
  }
}
