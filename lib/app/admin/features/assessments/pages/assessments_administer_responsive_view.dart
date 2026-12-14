import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_administer_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_administer_view.dart';

class AssessmentsAdministerResponsiveView extends StatelessWidget {
  const AssessmentsAdministerResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AssessmentsAdministerMobileView();
        }
        return const AssessmentsAdministerView();
      },
    );
  }
}
