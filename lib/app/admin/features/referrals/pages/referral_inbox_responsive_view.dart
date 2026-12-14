import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_inbox_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_inbox_view.dart';

class ReferralInboxResponsiveView extends StatelessWidget {
  const ReferralInboxResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ReferralInboxMobileView();
        }
        return const ReferralInboxView();
      },
    );
  }
}
