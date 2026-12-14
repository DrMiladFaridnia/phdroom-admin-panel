// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_widget_states.dart
//
// حالت‌های مشترک هر ویت: در حال بارگذاری / خالی / خطا با تلاش دوباره.
// جدا نگه داشته شده تا رندرکنندهٔ ویت و کارت نمودار همدیگر را import نکنند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/hatef_empty_art.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// آیا این ویت «خالی» است و باکسش نباید ساخته شود؟
///
/// رجیستری فقط می‌گوید ویت اعلام شده؛ داده ممکن است آماده ولی بی‌رکورد باشد.
/// loading/error/idle خالی حساب نمی‌شوند تا اسپینر و «تلاش دوباره» دیده شوند.
/// نوعِ ناشناخته را ناخالی می‌گیریم تا باکسِ در حال بارگذاری پنهان نشود.
bool dashboardWidgetIsEmpty(
  DashboardProvider provider,
  DashboardWidgetDef? def,
) {
  if (def == null) return true;
  final slot = provider.slot(def.key);
  if (slot.status != SlotStatus.ready) return false;
  final data = slot.data;
  if (data == null) return true;

  switch (def.key) {
    case 'customer_workflow':
      final workflow = (data as CustomerPayload?)?.workflow;
      // payload ممکن است هنوز از منبع دیگری نیامده باشد؛ null یعنی سرور
      // مسیری نفرستاده ⇒ باکس ساخته نمی‌شود.
      if (workflow == null) return true;
      return workflow.stages.isEmpty;
    case 'customer_quick_cards':
    case 'customer_quick_actions':
      final payload = data as CustomerPayload?;
      return payload == null ||
          (payload.rows.isEmpty && payload.quickActions.isEmpty);
  }

  if (data is CustomerPayload) return data.isEmpty;
  if (data is TablePayload) return data.isEmpty;
  if (data is ActivityPayload) return data.isEmpty;
  if (data is MapPayload) return data.isEmpty;
  if (data is AnalyticsResult) return data.isEmpty;
  if (data is QuickInsightsPayload) return data.isEmpty;
  if (data is List<KpiItem>) return data.isEmpty;
  if (data is List<DashboardEvent>) return data.isEmpty;
  return false;
}

class WidgetLoadingState extends StatelessWidget {
  const WidgetLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 120,
      child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
    );
  }
}

class WidgetEmptyState extends StatelessWidget {
  const WidgetEmptyState({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'داده‌ای موجود نیست',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$title در دامنهٔ فعلی رکوردی ندارد',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                color: context.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            SmartImage.asset(
              HatefEmptyArt.asset(HatefEmptyKind.generic),
              width: 160,
              height: 160,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) => Icon(
                Icons.inbox_outlined,
                size: 48,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WidgetErrorState extends StatelessWidget {
  const WidgetErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.isEmpty ? 'خطای نامشخص' : message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: context.primary),
              child: const Text(
                'تلاش دوباره',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SmartImage.asset(
              HatefEmptyArt.asset(HatefEmptyKind.error),
              width: 180,
              height: 180,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) => Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: context.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
