// ویو wrapper صفحه «تقویم، منابع و کارگاه‌ها» / دفتر زمان
// چیدمان «اپ» (عرض < ۹۰۰ — مرورگر باریک یا اپ نصب‌شده)
//   → CalendarSchedulingMobileView
// جادار
//   → CalendarSchedulingWorkspaceView
// ملاک همان appChromeModeOf است تا پیش‌نمایش اپ در مرورگر هم نسخهٔ اپ
// را ببیند نه ریسپانسیو دسکتاپ را.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_scheduling_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_scheduling_workspace_view.dart';

class CalendarSchedulingResponsiveView extends StatelessWidget {
  const CalendarSchedulingResponsiveView({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    if (appChromeModeOf(context)) {
      return CalendarSchedulingMobileView(initialTab: initialTab);
    }
    return CalendarSchedulingWorkspaceView(initialTab: initialTab);
  }
}
