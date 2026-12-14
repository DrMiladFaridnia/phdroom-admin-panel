import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervised_cases_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervised_cases_view.dart';

class SupervisedCasesResponsiveView extends StatelessWidget {
  const SupervisedCasesResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const SupervisedCasesMobileView();
        }
        return const SupervisedCasesView();
      },
    );
  }
}
