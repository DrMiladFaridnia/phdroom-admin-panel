import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_thread_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_thread_view.dart';

class SecureMessagingThreadResponsiveView extends StatelessWidget {
  const SecureMessagingThreadResponsiveView({super.key, required this.threadId});

  final int threadId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return SecureMessagingThreadMobileView(threadId: threadId);
        }
        return SecureMessagingThreadView(threadId: threadId);
      },
    );
  }
}
