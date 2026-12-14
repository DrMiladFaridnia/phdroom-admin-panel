import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_detail_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_detail_view.dart';

class GroupEventDetailResponsiveView extends StatelessWidget {
  const GroupEventDetailResponsiveView({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return GroupEventDetailMobileView(eventId: eventId);
        }
        return GroupEventDetailView(eventId: eventId);
      },
    );
  }
}
