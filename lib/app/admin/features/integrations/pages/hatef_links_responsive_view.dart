import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/integrations/pages/hatef_links_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/integrations/pages/hatef_links_view.dart';

class HatefLinksResponsiveView extends StatelessWidget {
  const HatefLinksResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const HatefLinksMobileView();
        }
        return const HatefLinksView();
      },
    );
  }
}
