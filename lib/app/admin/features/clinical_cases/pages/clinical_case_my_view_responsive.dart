import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_my_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_my_view_mobile.dart';

class ClinicalCaseMyViewResponsivePage extends StatelessWidget {
  const ClinicalCaseMyViewResponsivePage({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCaseMyViewMobilePage(caseId: caseId);
        }
        return ClinicalCaseMyViewPage(caseId: caseId);
      },
    );
  }
}
