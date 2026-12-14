import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_track_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_track_view.dart';

class ReferralTrackResponsiveView extends StatelessWidget {
  const ReferralTrackResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ReferralTrackMobileView();
        }
        return const ReferralTrackView();
      },
    );
  }
}
