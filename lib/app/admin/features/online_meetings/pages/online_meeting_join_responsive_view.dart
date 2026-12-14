import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_join_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_join_view.dart';

class OnlineMeetingJoinResponsiveView extends StatelessWidget {
  const OnlineMeetingJoinResponsiveView({super.key, this.roomId});

  final int? roomId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return OnlineMeetingJoinMobileView(roomId: roomId);
        }
        return OnlineMeetingJoinView(roomId: roomId);
      },
    );
  }
}
