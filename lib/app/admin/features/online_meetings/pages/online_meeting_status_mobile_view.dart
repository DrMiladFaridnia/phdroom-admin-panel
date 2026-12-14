import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_status_view.dart';

class OnlineMeetingStatusMobileView extends StatelessWidget {
  const OnlineMeetingStatusMobileView({super.key, required this.roomId});

  final int roomId;

  @override
  Widget build(BuildContext context) {
    return OnlineMeetingStatusView(roomId: roomId);
  }
}
