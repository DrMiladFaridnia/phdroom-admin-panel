import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_detail_view.dart';

class GroupEventDetailMobileView extends StatelessWidget {
  const GroupEventDetailMobileView({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context) {
    return GroupEventDetailView(eventId: eventId);
  }
}
