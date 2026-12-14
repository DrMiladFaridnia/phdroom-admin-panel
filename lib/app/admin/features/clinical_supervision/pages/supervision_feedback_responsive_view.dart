import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervision_feedback_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervision_feedback_view.dart';

class SupervisionFeedbackResponsiveView extends StatelessWidget {
  const SupervisionFeedbackResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const SupervisionFeedbackMobileView();
        }
        return const SupervisionFeedbackView();
      },
    );
  }
}
