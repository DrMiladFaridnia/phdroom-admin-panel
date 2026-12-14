// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/counselor_mobile_dashboard_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components__components__0.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_performance_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_stats_grid.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_quick_actions.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_recent_introductions.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_intro_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_today_sessions.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_alerts_section.dart';

/// داشبورد موبایل مشاور — فقط محتوای بین Header و Footer موجود
///
/// ترتیب دقیق مطابق پرامپت:
/// عملکرد مرکز → چهار کارت آماری → عملیات سریع → آخرین معرفی‌ها →
/// نمودار معرفی‌ها + جلسات امروز → اعلان‌ها و هشدارها
///
/// همان الگوی Fixed-Design-Width پروژه (CustomerHomeView) استفاده شده تا
/// تناسبات و اندازه‌ها در هر عرض موبایل دقیق بمانند.
class CounselorMobileDashboardView extends StatelessWidget {
  const CounselorMobileDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    // FittedBox روی کل داشبورد در هر فریم اسکرول کل درخت را scale می‌کرد.
    const sections = <Widget>[
      RepaintBoundary(child: MobilePerformanceCard()),
      SizedBox(height: 22),
      RepaintBoundary(child: MobileStatsGrid()),
      SizedBox(height: 26),
      _SectionTitle('عملیات سریع'),
      SizedBox(height: 14),
      RepaintBoundary(child: MobileQuickActions()),
      SizedBox(height: 26),
      _SectionTitle('مراکز فعال به تفکیک استان'),
      SizedBox(height: 14),
      RepaintBoundary(
        child: SizedBox(
          height: 320,
          child: AdminMetricsIranMapCard(showHeader: false),
        ),
      ),
      SizedBox(height: 26),
      MobileIntroSectionHeader(title: 'آخرین معرفی‌ها'),
      SizedBox(height: 14),
      RepaintBoundary(child: MobileRecentIntroductions()),
      SizedBox(height: 26),
      RepaintBoundary(child: _DoubleSection()),
      SizedBox(height: 26),
      RepaintBoundary(child: MobileAlertsSection()),
      SizedBox(height: 24),
    ];
    // فاصلهٔ فوتر ادمین را MobilePageScaffold داخل اسکرول inject می‌کند.
    return MobilePageScaffold(
      backgroundColor: AcnooAppColors.kWhiteColor,
      bodyScrollable: false,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              MobileAdvisorSpacing.pageH,
              10,
              MobileAdvisorSpacing.pageH,
              28,
            ),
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
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: MobileAdvisorTextStyles.sectionTitle(context));
  }
}

/// دو کارت: نمودار معرفی‌ها (بالا) + جلسات امروز (زیر آن)
class _DoubleSection extends StatelessWidget {
  const _DoubleSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: const [
        SizedBox(height: 280, child: MobileIntroductionsChart()),
        SizedBox(height: MobileAdvisorSpacing.gap),
        SizedBox(height: 300, child: MobileTodaySessions()),
      ],
    );
  }
}
