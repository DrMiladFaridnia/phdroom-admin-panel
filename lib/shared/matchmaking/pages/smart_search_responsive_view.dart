// lib/app/pages/common/smart_search_responsive_view.dart
//
// ویو wrapper برای جستجوی هوشمند — تفکیک بر بستر اجرا، نه عرض صفحه:
//  - اپ نصب‌شده (اندروید/iOS) → smart_search_mobile_view (طرح اختصاصی اپ)
//  - مرورگر (وب) در هر عرضی → smart_search_desktop_view (خودش ریسپانسیو
//    است: گرید ۱/۲/۳ ستون) تا آدرس دکمه‌ها و رفتار دقیقاً مثل دسکتاپ باشد.
// این فایل برای پاسخگویی به نیاز «توی حالت اپ چه برای ادمین چه برای
// کاستومرها smart_search_mobile_view نمایش داده بشه، برای دسکتاپ فایل دسکتاپ»
// ساخته شده است.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/smart_search_mobile_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/views/smart_search_desktop_view.dart';

class SmartSearchResponsiveView extends StatelessWidget {
  const SmartSearchResponsiveView({
    super.key,
    this.customerId,
    this.caseId,
  });

  /// اگر مشخص شود، جستجوی کارشناسی برای این متقاضی انجام می‌شود.
  final int? customerId;

  /// شناسه پرونده (برای دسکتاپ)
  final int? caseId;

  @override
  Widget build(BuildContext context) {
    // مرورگر/وب (حتی سایز موبایل): همان حالت دسکتاپِ ریسپانسیو.
    if (!appChromeModeOf(context)) {
      return SmartSearchDesktopView(
        customerId: customerId,
        caseId: caseId,
      );
    }
    // اپ نصب‌شده: طرح اختصاصی موبایل.
    return SmartSearchMobileView(
      customerId: customerId,
      caseId: caseId,
    );
  }
}