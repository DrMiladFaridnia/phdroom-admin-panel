import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_plans_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_plans_list_view.dart';

class ClientPlansListResponsiveView extends StatelessWidget {
  const ClientPlansListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const ClientPlansListMobileView();
        }
        return const ClientPlansListView();
      },
    );
  }
}
