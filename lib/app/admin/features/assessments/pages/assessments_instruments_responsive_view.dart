import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_instruments_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_instruments_view.dart';

class AssessmentsInstrumentsResponsiveView extends StatelessWidget {
  const AssessmentsInstrumentsResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AssessmentsInstrumentsMobileView();
        }
        return const AssessmentsInstrumentsView();
      },
    );
  }
}
