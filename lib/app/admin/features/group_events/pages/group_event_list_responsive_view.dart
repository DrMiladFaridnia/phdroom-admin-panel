import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_list_view.dart';

class GroupEventListResponsiveView extends StatelessWidget {
  const GroupEventListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const GroupEventListMobileView();
        }
        return const GroupEventListView();
      },
    );
  }
}
