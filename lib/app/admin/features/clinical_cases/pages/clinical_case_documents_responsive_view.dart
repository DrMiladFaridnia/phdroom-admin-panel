import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_documents_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_documents_view.dart';

class ClinicalCaseDocumentsResponsiveView extends StatelessWidget {
  const ClinicalCaseDocumentsResponsiveView({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCaseDocumentsMobileView(caseId: caseId);
        }
        return ClinicalCaseDocumentsView(caseId: caseId);
      },
    );
  }
}
