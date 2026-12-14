import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_attendance_view.dart';

class GroupEventAttendanceMobileView extends StatelessWidget {
  const GroupEventAttendanceMobileView({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context) {
    return GroupEventAttendanceView(eventId: eventId);
  }
}
