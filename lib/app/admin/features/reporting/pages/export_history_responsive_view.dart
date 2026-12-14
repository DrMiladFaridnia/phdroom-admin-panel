import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/reporting/pages/export_history_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/export_history_view.dart';

class ExportHistoryResponsiveView extends StatelessWidget {
  const ExportHistoryResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ExportHistoryMobileView();
        }
        return const ExportHistoryView();
      },
    );
  }
}
