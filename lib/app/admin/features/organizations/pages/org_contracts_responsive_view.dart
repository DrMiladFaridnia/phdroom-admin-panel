import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/organizations/pages/org_contracts_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/organizations/pages/org_contracts_view.dart';

class OrgContractsResponsiveView extends StatelessWidget {
  const OrgContractsResponsiveView({super.key, this.organizationId});

  final int? organizationId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return OrgContractsMobileView(organizationId: organizationId);
        }
        return OrgContractsView(organizationId: organizationId);
      },
    );
  }
}
