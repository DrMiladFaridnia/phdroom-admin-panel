import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_members_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_members_view.dart';

class ClinicalCaseMembersResponsiveView extends StatelessWidget {
  const ClinicalCaseMembersResponsiveView({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ClinicalCaseMembersMobileView(caseId: caseId);
        }
        return ClinicalCaseMembersView(caseId: caseId);
      },
    );
  }
}
