import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_waiting_view.dart';

class OnlineMeetingWaitingMobileView extends StatelessWidget {
  const OnlineMeetingWaitingMobileView({super.key, required this.roomId});

  final int roomId;

  @override
  Widget build(BuildContext context) {
    return OnlineMeetingWaitingView(roomId: roomId);
  }
}
