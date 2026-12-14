// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/admin_metrics_dashboard_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components__components__0.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/counselor_mobile_dashboard_view.dart';

/// داشبورد تحلیل همسانگزینی
///
/// - سایز موبایل → داشبورد موبایل مشاور (محتوای بین هدر و فوتر موجود)
/// - سایز دسکتاپ/ویندوز → داشبورد مدیریتی فعلی (Main Content فقط)
class AdminMetricsDashboardView extends StatelessWidget {
  const AdminMetricsDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 720;
        if (isMobile) {
          return const CounselorMobileDashboardView();
        }
        return _buildDesktop(context);
      },
    );
  }

  Widget _buildDesktop(BuildContext context) {
    const sections = <Widget>[
      RepaintBoundary(child: _PageHeader()),
      SizedBox(height: 22),
      RepaintBoundary(child: AdminMetricsKpiRow()),
      SizedBox(height: AdminMetricsSpacing.gap),
      RepaintBoundary(child: _ChartGrid()),
      SizedBox(height: AdminMetricsSpacing.gapSmall),
      RepaintBoundary(child: _BottomGrid()),
    ];
    return Scaffold(
      backgroundColor: AdminMetricsColors.pageBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1536),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 24,
                    vertical: 24,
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
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('داشبورد مدیریتی', style: AdminMetricsTextStyles.pageTitle()),
        const SizedBox(height: 8),
        Text(
          'نمای کلی از عملکرد مراکز و فعالیتهای سامانه',
          style: AdminMetricsTextStyles.pageSubtitle(),
        ),
        const SizedBox(height: 6),
        Text(
          'داده نمایشی — اعداد این صفحه نمونه هستند و از سامانه خوانده نمی‌شوند.',
          style: AdminMetricsTextStyles.pageSubtitle(),
        ),
      ],
    );
  }
}

/// ردیف نمودارها: نمودار خطی عریضتر (۴۰٪) + دونات (۳۰٪) + نقشه (۳۰٪)
class _ChartGrid extends StatelessWidget {
  const _ChartGrid();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = AdminMetricsSpacing.gap;

        if (width < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 320, child: AdminMetricsTrendsChartCard()),
              SizedBox(height: gap),
              const SizedBox(height: 320, child: AdminMetricsStatusDonutCard()),
              SizedBox(height: gap),
              const SizedBox(height: 460, child: AdminMetricsIranMapCard()),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 8,
              child: SizedBox(
                height: AdminMetricsSpacing.chartCardHeight,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: gap),
                  child: const AdminMetricsTrendsChartCard(),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: SizedBox(
                height: AdminMetricsSpacing.chartCardHeight,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: gap),
                  child: const AdminMetricsStatusDonutCard(),
                ),
              ),
            ),
            Expanded(
              flex: 8,
              child: SizedBox(
                height: AdminMetricsSpacing.chartCardHeight,
                child: const AdminMetricsIranMapCard(),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// ردیف پایین: جدول مراکز برتر (عریضتر) + فعالیتها + اطلاعیهها
class _BottomGrid extends StatelessWidget {
  const _BottomGrid();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = AdminMetricsSpacing.gap;

        if (width < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(
                height: 430,
                child: AdminMetricsTopCentersTableCard(),
              ),
              SizedBox(height: gap),
              const SizedBox(
                height: 430,
                child: AdminMetricsRecentActivitiesCard(),
              ),
              SizedBox(height: gap),
              const SizedBox(height: 430, child: AdminMetricsAlertsCard()),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 9,
              child: SizedBox(
                height: 430,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: gap),
                  child: const AdminMetricsTopCentersTableCard(),
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 430,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: gap),
                  child: const AdminMetricsRecentActivitiesCard(),
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 430,
                child: const AdminMetricsAlertsCard(),
              ),
            ),
          ],
        );
      },
    );
  }
}
