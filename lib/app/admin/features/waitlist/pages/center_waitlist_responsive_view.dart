import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/waitlist/pages/center_waitlist_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/waitlist/pages/center_waitlist_view.dart';

class CenterWaitlistResponsiveView extends StatelessWidget {
  const CenterWaitlistResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const CenterWaitlistMobileView();
        }
        return const CenterWaitlistView();
      },
    );
  }
}
