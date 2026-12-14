import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/support_center/pages/center_ticket_detail_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/support_center/pages/center_ticket_detail_view.dart';

class CenterTicketDetailResponsiveView extends StatelessWidget {
  const CenterTicketDetailResponsiveView({super.key, required this.ticketId});

  final int ticketId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return CenterTicketDetailMobileView(ticketId: ticketId);
        }
        return CenterTicketDetailView(ticketId: ticketId);
      },
    );
  }
}
