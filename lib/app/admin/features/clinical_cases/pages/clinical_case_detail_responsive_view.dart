import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_view.dart';

class ClinicalCaseDetailResponsiveView extends StatelessWidget {
  const ClinicalCaseDetailResponsiveView({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCaseDetailMobileView(caseId: caseId);
        }
        return ClinicalCaseDetailView(caseId: caseId);
      },
    );
  }
}
