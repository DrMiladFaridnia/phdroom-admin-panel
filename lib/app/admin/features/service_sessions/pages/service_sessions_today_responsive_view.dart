import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_sessions_today_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_sessions_today_view.dart';

class ServiceSessionsTodayResponsiveView extends StatelessWidget {
  const ServiceSessionsTodayResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ServiceSessionsTodayMobileView();
        }
        return const ServiceSessionsTodayView();
      },
    );
  }
}
