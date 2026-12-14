import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_waiting_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_waiting_view.dart';

class OnlineMeetingWaitingResponsiveView extends StatelessWidget {
  const OnlineMeetingWaitingResponsiveView({super.key, required this.roomId});

  final int roomId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return OnlineMeetingWaitingMobileView(roomId: roomId);
        }
        return OnlineMeetingWaitingView(roomId: roomId);
      },
    );
  }
}
