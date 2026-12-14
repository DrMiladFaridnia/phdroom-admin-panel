// Wrapper · آستانه ۷۶۸ (R-PAG-05).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/screening/pages/screening_triage_view.dart';

class ScreeningTriageResponsiveView extends StatelessWidget {
  const ScreeningTriageResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final _ = constraints.maxWidth < 768;
        return const ScreeningTriageView();
      },
    );
  }
}
