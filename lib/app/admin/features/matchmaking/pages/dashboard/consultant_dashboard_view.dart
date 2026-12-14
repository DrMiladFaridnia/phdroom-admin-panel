// lib/app/pages/dashboard/pages/consultant_dashboard_view.dart

import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/_matchmaking_dashboard/matchmaking_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_mobile_consultant_dashboard/mobile_consultant_dashboard_view.dart';

/// داشبورد مشاور/واسط — ریسپانسیو:
/// در صفحهٔ موبایل، نسخهٔ موبایل و در صفحه‌های بزرگ‌تر نسخهٔ دسکتاپ نمایش داده می‌شود.
class ConsultantDashboardView extends StatelessWidget {
  const ConsultantDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = rf.ResponsiveBreakpoints.of(
      context,
    ).smallerThan(BreakpointName.SM.name);
    return isMobile
        ? const MobileConsultantDashboardView()
        : const MatchmakingDashboardView();
  }
}
