import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/accounting/pages/ledger_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/ledger_view.dart';

class LedgerResponsiveView extends StatelessWidget {
  const LedgerResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const LedgerMobileView();
        }
        return const LedgerView();
      },
    );
  }
}
