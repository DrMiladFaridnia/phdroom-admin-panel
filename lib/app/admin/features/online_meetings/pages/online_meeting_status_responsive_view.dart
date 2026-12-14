import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_status_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_status_view.dart';

class OnlineMeetingStatusResponsiveView extends StatelessWidget {
  const OnlineMeetingStatusResponsiveView({super.key, required this.roomId});

  final int roomId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return OnlineMeetingStatusMobileView(roomId: roomId);
        }
        return OnlineMeetingStatusView(roomId: roomId);
      },
    );
  }
}
