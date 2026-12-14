import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/reporting/pages/run_report_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/run_report_view.dart';

class RunReportResponsiveView extends StatelessWidget {
  const RunReportResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const RunReportMobileView();
        }
        return const RunReportView();
      },
    );
  }
}
