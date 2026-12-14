import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_notes_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_notes_view.dart';

class ClinicalCaseNotesResponsiveView extends StatelessWidget {
  const ClinicalCaseNotesResponsiveView({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCaseNotesMobileView(caseId: caseId);
        }
        return ClinicalCaseNotesView(caseId: caseId);
      },
    );
  }
}
