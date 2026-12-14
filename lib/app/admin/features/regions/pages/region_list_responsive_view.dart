// lib/app/pages/regions/region_list_responsive_view.dart
//
// ساختار اصلی مدیریت موسسه‌ها/مراکز:
// عرض < ۹۰۰ → RegionListMobileView (همان ساختار با Drawer)
// جادار     → RegionListView

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/region_list_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/region_list_view.dart';

class RegionListResponsiveView extends StatelessWidget {
  const RegionListResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    if (appChromeModeOf(context)) {
      return const RegionListMobileView();
    }
    return const RegionListView();
  }
}
