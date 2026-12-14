import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/care_plans/pages/therapist_homework_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/therapist_homework_list_view.dart';

class TherapistHomeworkListResponsiveView extends StatelessWidget {
  const TherapistHomeworkListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const TherapistHomeworkListMobileView();
        }
        return const TherapistHomeworkListView();
      },
    );
  }
}
