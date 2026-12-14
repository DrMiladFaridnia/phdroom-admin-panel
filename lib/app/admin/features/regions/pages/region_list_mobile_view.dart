// lib/app/pages/regions/region_list_mobile_view.dart
//
// نسخهٔ اپ (عرض < ۹۰۰) — همان ساختار اصلی صفحهٔ موسسه‌ها/مراکز
// (سایدبار به‌صورت Drawer + جزئیات)، فقط در چیدمان موبایل.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/regions/pages/region_list_view.dart';

class RegionListMobileView extends StatelessWidget {
  const RegionListMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return const RegionListView();
  }
}
