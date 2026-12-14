// ویو wrapper «مدیریت مرکز» — یک مسیر برای هر دو بستر:
// عرض < ۹۰۰ (چیدمان اپ) → CentersManageMobileView
// جادار                    → CentersManageView (دسکتاپ)
// ملاک تنها عرض است: مرورگر باریک همان نمای اپ را می‌بیند، نه ریسپانسیوِ دسکتاپ.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_view.dart';

class CentersManageResponsiveView extends StatelessWidget {
  const CentersManageResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    if (appChromeModeOf(context)) {
      return const CentersManageMobileView();
    }
    return const CentersManageView();
  }
}
