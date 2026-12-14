import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/support_center/pages/center_ticket_inbox_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/support_center/pages/center_ticket_inbox_view.dart';

class CenterTicketInboxResponsiveView extends StatelessWidget {
  const CenterTicketInboxResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const CenterTicketInboxMobileView();
        }
        return const CenterTicketInboxView();
      },
    );
  }
}
