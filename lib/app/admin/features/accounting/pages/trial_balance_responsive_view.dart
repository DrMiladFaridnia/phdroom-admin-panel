import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/accounting/pages/trial_balance_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/trial_balance_view.dart';

class TrialBalanceResponsiveView extends StatelessWidget {
  const TrialBalanceResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const TrialBalanceMobileView();
        }
        return const TrialBalanceView();
      },
    );
  }
}
