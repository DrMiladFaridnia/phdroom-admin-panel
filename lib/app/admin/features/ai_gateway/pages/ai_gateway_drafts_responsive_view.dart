import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_drafts_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_drafts_view.dart';

class AiGatewayDraftsResponsiveView extends StatelessWidget {
  const AiGatewayDraftsResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AiGatewayDraftsMobileView();
        }
        return const AiGatewayDraftsView();
      },
    );
  }
}
