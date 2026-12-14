import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_inbox_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_inbox_view.dart';

class SecureMessagingInboxResponsiveView extends StatelessWidget {
  const SecureMessagingInboxResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const SecureMessagingInboxMobileView();
        }
        return const SecureMessagingInboxView();
      },
    );
  }
}
