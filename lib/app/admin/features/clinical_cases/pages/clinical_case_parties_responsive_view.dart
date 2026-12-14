import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_parties_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_parties_view.dart';

class ClinicalCasePartiesResponsiveView extends StatelessWidget {
  const ClinicalCasePartiesResponsiveView({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCasePartiesMobileView(caseId: caseId);
        }
        return ClinicalCasePartiesView(caseId: caseId);
      },
    );
  }
}
