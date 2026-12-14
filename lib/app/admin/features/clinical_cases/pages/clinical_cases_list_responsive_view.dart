import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_cases_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_cases_list_view.dart';

class ClinicalCasesListResponsiveView extends StatelessWidget {
  const ClinicalCasesListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ClinicalCasesListMobileView();
        }
        return const ClinicalCasesListView();
      },
    );
  }
}
