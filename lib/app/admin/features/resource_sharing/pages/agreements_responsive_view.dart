import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/resource_sharing/pages/agreements_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/resource_sharing/pages/agreements_view.dart';

class AgreementsResponsiveView extends StatelessWidget {
  const AgreementsResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AgreementsMobileView();
        }
        return const AgreementsView();
      },
    );
  }
}
