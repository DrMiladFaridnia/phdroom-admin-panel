import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/resource_sharing/pages/shared_capacity_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/resource_sharing/pages/shared_capacity_view.dart';

class SharedCapacityResponsiveView extends StatelessWidget {
  const SharedCapacityResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const SharedCapacityMobileView();
        }
        return const SharedCapacityView();
      },
    );
  }
}
