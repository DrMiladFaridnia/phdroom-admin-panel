import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_logs_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_logs_view.dart';

class AiGatewayLogsResponsiveView extends StatelessWidget {
  const AiGatewayLogsResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const AiGatewayLogsMobileView();
        }
        return const AiGatewayLogsView();
      },
    );
  }
}
