// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/_ecommerce_admin_dashboard.dart
//
// 🏠 دروازهٔ /dashboard
//
//   - customer → ApplicantDashboardView
//   - staff + Taban (center_id=46) → IndicatorsResponsiveView (desk + reports)
//   - staff + Hatef/دل‌آرام (etc.) → ManagerDashboardView (همسان‌گزینی)
//
// کاوشگر «تحلیل داده‌ها» به /advanced-reports منتقل شده است.
// هدر و سایدبار از shell_route_wrapper می‌آید.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/brand_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/indicators_responsive_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/_applicant_dashboard/applicant_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_manager_dashboard/manager_dashboard_view.dart';

class ECommerceAdminDashboardView extends StatelessWidget {
  const ECommerceAdminDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final authIsCustomer =
        context.select<AuthProvider, bool>((a) => (a.userType == 'customer'));
    if (authIsCustomer) {
      return const ApplicantDashboardView();
    }

    // Same active-center sources as the «مرکز فعال: تابان» badge — not a
    // stale/null CenterProvider alone (region-only -1/34 or refresh race).
    final centerId =
        context.select<CenterProvider, int>((c) => c.centerId);
    final brandCid =
        context.select<BrandProvider, int>((b) => b.centerId);
    final sidebarCid =
        context.select<SidebarMenuProvider, int>((s) => s.currentCenterId);
    final sidebarMenus = context
        .select<SidebarMenuProvider, List<SidebarGroup>>((s) => s.menus);

    var resolved = centerId;
    if (!isTabanCenter(resolved)) {
      if (isTabanCenter(brandCid)) {
        resolved = brandCid;
      } else if (isTabanCenter(sidebarCid)) {
        resolved = sidebarCid;
      } else {
        for (final g in sidebarMenus) {
          final cid =
              g.centerId ?? (g.center?['id'] as num?)?.toInt() ?? -1;
          if (g.isCenter && isTabanCenter(cid)) {
            resolved = cid;
            break;
          }
        }
      }
    }

    // Taban counseling center: visual KPI/charts + reports — never Hatef
    // matchmaking KPIs («ازدواج‌های ثبت‌شده», …) while center 46 is active.
    if (isTabanCenter(resolved)) {
      if (centerId != kTabanCenterId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          resolveAndSyncCenterScope(context);
          final c = Provider.of<CenterProvider>(context, listen: false);
          if (c.centerId != kTabanCenterId) {
            c.setCenter(
              centerId: kTabanCenterId,
              regionId: c.regionId > 0 ? c.regionId : kTabanRegionId,
            );
          }
        });
      }
      return const IndicatorsResponsiveView(initialTab: 'today');
    }
    return const ManagerDashboardView();
  }
}
