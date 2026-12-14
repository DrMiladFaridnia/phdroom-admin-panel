import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_lock_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_lock_view.dart';

class ServiceSessionLockResponsiveView extends StatelessWidget {
  const ServiceSessionLockResponsiveView({super.key, required this.sessionId});

  final int sessionId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return ServiceSessionLockMobileView(sessionId: sessionId);
        }
        return ServiceSessionLockView(sessionId: sessionId);
      },
    );
  }
}
