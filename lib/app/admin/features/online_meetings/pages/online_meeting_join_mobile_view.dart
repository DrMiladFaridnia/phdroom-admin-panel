import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_join_view.dart';

/// Mobile layout reuses the same Admin UI Kit body (narrow column).
class OnlineMeetingJoinMobileView extends StatelessWidget {
  const OnlineMeetingJoinMobileView({super.key, this.roomId});

  final int? roomId;

  @override
  Widget build(BuildContext context) {
    return OnlineMeetingJoinView(roomId: roomId);
  }
}
