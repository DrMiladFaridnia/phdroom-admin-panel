import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_progress_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_progress_view.dart';

class AssessmentsProgressResponsiveView extends StatelessWidget {
  const AssessmentsProgressResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AssessmentsProgressMobileView();
        }
        return const AssessmentsProgressView();
      },
    );
  }
}
