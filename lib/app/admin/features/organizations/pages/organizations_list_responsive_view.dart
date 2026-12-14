import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/organizations/pages/organizations_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/organizations/pages/organizations_list_view.dart';

class OrganizationsListResponsiveView extends StatelessWidget {
  const OrganizationsListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const OrganizationsListMobileView();
        }
        return const OrganizationsListView();
      },
    );
  }
}
