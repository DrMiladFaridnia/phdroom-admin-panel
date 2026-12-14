import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/accounting/pages/settlements_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/settlements_view.dart';

class SettlementsResponsiveView extends StatelessWidget {
  const SettlementsResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const SettlementsMobileView();
        }
        return const SettlementsView();
      },
    );
  }
}
