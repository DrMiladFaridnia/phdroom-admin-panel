import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_detail_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_detail_view.dart';

class ServiceSessionDetailResponsiveView extends StatelessWidget {
  const ServiceSessionDetailResponsiveView({super.key, required this.sessionId});

  final int sessionId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ServiceSessionDetailMobileView(sessionId: sessionId);
        }
        return ServiceSessionDetailView(sessionId: sessionId);
      },
    );
  }
}
