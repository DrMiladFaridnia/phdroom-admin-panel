// lib/app/pages/common/case_detail_responsive_view.dart
//
// ویو wrapper برای جزئیات پرونده — در حالت موبایل case_detail_mobile_view
// و در حالت دسکتاپ case_detail_view نمایش داده می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/views/case_detail_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/views/case_detail_mobile_view.dart';

class CaseDetailResponsiveView extends StatelessWidget {
  const CaseDetailResponsiveView({
    super.key,
    this.caseId,
  });

  final int? caseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        if (isMobile) {
          return CaseDetailMobileView(caseId: caseId);
        }
        return CaseDetailView(caseId: caseId);
      },
    );
  }
}
