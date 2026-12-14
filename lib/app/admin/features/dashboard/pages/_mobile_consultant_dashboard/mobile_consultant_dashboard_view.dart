// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/mobile_consultant_dashboard_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components__components__2.dart';

/// داشبورد موبایل مشاور سامانه همسان‌گزینی
///
/// فقط محتوای اصلی بین Header و Bottom Navigation موجود.
class MobileConsultantDashboardView extends StatelessWidget {
  const MobileConsultantDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    const sections = <Widget>[
      RepaintBoundary(child: MobilePerformanceCard()),
      SizedBox(height: 24),
      RepaintBoundary(child: MobileStatGrid()),
      SizedBox(height: 24),
      RepaintBoundary(child: MobileQuickActions()),
      SizedBox(height: 24),
      RepaintBoundary(child: MobileRecentIntroductions()),
      SizedBox(height: 24),
      RepaintBoundary(child: MobileTodaySessions()),
    ];
    return Scaffold(
      backgroundColor: MobileConsultantColors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => sections[index],
                    childCount: sections.length,
                    addAutomaticKeepAlives: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
