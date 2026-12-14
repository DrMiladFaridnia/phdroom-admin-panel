import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_subscription_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_subscription_view.dart';

class CenterSubscriptionResponsiveView extends StatelessWidget {
  const CenterSubscriptionResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const CenterSubscriptionMobileView();
        }
        return const CenterSubscriptionView();
      },
    );
  }
}