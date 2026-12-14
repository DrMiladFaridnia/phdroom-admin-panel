import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_attendance_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_attendance_view.dart';

class GroupEventAttendanceResponsiveView extends StatelessWidget {
  const GroupEventAttendanceResponsiveView({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return GroupEventAttendanceMobileView(eventId: eventId);
        }
        return GroupEventAttendanceView(eventId: eventId);
      },
    );
  }
}
