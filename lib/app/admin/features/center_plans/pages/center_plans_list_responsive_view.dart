import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plans_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plans_list_view.dart';

class CenterPlansListResponsiveView extends StatelessWidget {
  const CenterPlansListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const CenterPlansListMobileView();
        }
        return const CenterPlansListView();
      },
    );
  }
}
