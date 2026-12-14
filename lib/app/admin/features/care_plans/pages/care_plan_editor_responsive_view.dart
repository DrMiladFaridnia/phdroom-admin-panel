import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/care_plans/pages/care_plan_editor_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/care_plan_editor_view.dart';

class CarePlanEditorResponsiveView extends StatelessWidget {
  const CarePlanEditorResponsiveView({super.key, this.planId});

  final int? planId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return CarePlanEditorMobileView(planId: planId);
        }
        return CarePlanEditorView(planId: planId);
      },
    );
  }
}
