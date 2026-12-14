import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_config_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_config_view.dart';

class AiGatewayConfigResponsiveView extends StatelessWidget {
  const AiGatewayConfigResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AiGatewayConfigMobileView();
        }
        return const AiGatewayConfigView();
      },
    );
  }
}
