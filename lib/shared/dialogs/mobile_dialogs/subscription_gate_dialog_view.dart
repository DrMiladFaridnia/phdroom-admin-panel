// lib/app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart
// گیت مشترک اشتراک/سهمیه (§57/#59) — با کیت موجود دیالوگ‌ها.
// پیام‌ها بر اساس کد ماشین‌خوان بک‌اند انتخاب می‌شوند (§37)؛
// سه شکل دارد: قفل (خرید اشتراک)، سهمیه تمام‌شده (افزایش سهمیه)،
// و فاصلهٔ «هر N روز» (شمارش معکوس؛ خریدن کوتاه‌اش نمی‌کند).
// CTA: مشاهده پلن‌ها / افزایش سهمیه. صفحه Error خشک نداریم.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_add_quota_dialog_view.dart';

/// باز کردن گیت بر اساس کد خطای سرور؛ اگر کاربر CTA را زد true برمی‌گردد.
Future<bool> showSubscriptionGateDialog(
  BuildContext context, {
  required String errorCode,
  String? featureKey,
  String? featureTitle,
  String? messageOverride,
  DateTime? nextAvailableAt,
  bool allowPurchaseCta = true,
  void Function()? onMore,
}) async {
  final kind = CommerceErrorHandler.kindOf(errorCode);
  final isQuota = kind == CommerceErrorKind.quotaExceeded;
  final isCooldown = kind == CommerceErrorKind.cooldown;
  final isExam = kind == CommerceErrorKind.testPurchase;
  final canBuy = allowPurchaseCta && !isCooldown;

  // سرور همیشه دقیق‌تر است؛ اگر در پاسخ نبود، از کاتالوگ زنجیره خوانده می‌شود.
  var unlockAt = nextAvailableAt;
  if (isCooldown && unlockAt == null && featureKey != null) {
    unlockAt =
        context.read<SubscriptionProvider>().capability(featureKey).nextAvailableAt;
  }
  final countdown = unlockAt == null
      ? null
      : CommerceErrorHandler.durationText(unlockAt.difference(DateTime.now()));

  // شیت/دیالوگ روی rootNavigator می‌نشیند (showMobileDialog) ولی این کلوژرها
  // context صفحه (ناوبر تودرتوی ShellRoute) را می‌گیرند؛ pop بدون rootNavigator
  // خودِ صفحه را می‌بندد و صفحهٔ سفید با assertion خطا باقی می‌ماند.
  final result = await showMobileDialog<bool>(
    context,
    MobileDialogSheet(
      headerIcon: isCooldown
          ? Icons.schedule_rounded
          : isQuota
              ? Icons.speed_rounded
              : isExam
                  ? Icons.assignment_rounded
                  : Icons.lock_clock_rounded,
      title: isCooldown
          ? 'زمان مصرف بعدی هنوز نرسیده است'
          : isQuota
              ? 'سهمیه شما به پایان رسیده'
              : isExam
                  ? 'این آزمون را نخریده‌اید'
                  : 'این قابلیت در اشتراک فعلی شما فعال نیست',
      subtitle: isCooldown && countdown != null
          ? 'شما می‌توانید هر دوره یک بار مصرف کنید؛ '
              'زمان باقیمانده: $countdown.'
          : messageOverride ??
              (countdown == null
                  ? CommerceErrorHandler.fallbackMessage(errorCode)
                  : 'زمان باقیمانده: $countdown.'),
      children: [
        const SizedBox(height: 8),
        Align(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCooldown
                  ? MDialogs.purpleTint
                  : isQuota
                      ? MDialogs.orangeTint
                      : isExam
                          ? MDialogs.goldTint
                          : MDialogs.pinkTint,
            ),
            child: Icon(
              isCooldown
                  ? Icons.schedule_rounded
                  : isQuota
                      ? Icons.speed_rounded
                      : isExam
                          ? Icons.shopping_bag_rounded
                          : Icons.lock_outline_rounded,
              size: 42,
              color: isCooldown
                  ? MDialogs.purple
                  : isQuota
                      ? MDialogs.orange
                      : isExam
                          ? MDialogs.gold
                          : MDialogs.magenta,
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (isCooldown)
          const MDialogSecurityNote(
            text: 'با خرید سهمیهٔ بیشتر، فاصلهٔ زمانی کوتاه‌تر نمی‌شود.',
          )
        else if (!canBuy)
          MDialogSecurityNote(
            text: isQuota
                ? 'برای ادامه، سهمیهٔ اشتراک مرکز یا مؤسسه باید افزایش یابد.'
                : 'این قابلیت فقط با اشتراک فعال مرکز یا مؤسسه در دسترس است.',
          )
        else if (isQuota)
          MDialogPrimaryButton(
            label: 'افزایش سهمیه',
            icon: Icons.add_circle_outline_rounded,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          )
        else if (isExam)
          MDialogPrimaryButton(
            label: 'خرید این آزمون',
            icon: Icons.shopping_bag_rounded,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          )
        else
          MDialogPrimaryButton(
            label: 'مشاهده پلن‌ها',
            icon: Icons.workspace_premium_rounded,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          ),
        const SizedBox(height: 10),
        MDialogSecondaryButton(
          label: canBuy ? 'بعداً' : 'فهمیدم',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(height: 12),
        const MDialogSecurityNote(
          text: 'مقادیر سهمیه و دسترسی توسط سرور بررسی می‌شود.',
        ),
      ],
    ),
  );
  if (result == true) {
    if (isQuota && featureKey != null && featureKey.isNotEmpty) {
      if (context.mounted) {
        await showAddFeatureQuotaDialog(
          context,
          featureKey: featureKey,
          featureTitle: featureTitle ?? 'این قابلیت',
        );
      }
    } else {
      onMore?.call();
    }
    return true;
  }
  return false;
}

/// نسخه Contextual برای استفاده داخل صفحات Smart Search / Match Request.
class SubscriptionGateDialog extends StatelessWidget {
  const SubscriptionGateDialog({
    super.key,
    required this.errorCode,
    this.featureKey,
    this.featureTitle,
  });

  final String errorCode;
  final String? featureKey;
  final String? featureTitle;

  @override
  Widget build(BuildContext context) {
    final sub = context.watch<SubscriptionProvider>();
    final ent =
        featureKey == null ? const Entitlement.notGranted() : sub.capability(featureKey!);
    final isQuota =
        CommerceErrorHandler.kindOf(errorCode) == CommerceErrorKind.quotaExceeded;
    final remaining = isQuota ? ent.remaining?.round() : null;
    return MobileDialogSheet(
      headerIcon: isQuota ? Icons.speed_rounded : Icons.lock_clock_rounded,
      title: isQuota
          ? 'سهمیه شما به پایان رسیده.'
          : 'این قابلیت در اشتراک فعلی شما فعال نیست.',
      subtitle: remaining != null && remaining > 0
          ? '$remaining جستجوی باقی‌مانده دارید.'
          : CommerceErrorHandler.fallbackMessage(errorCode),
      children: [
        const SizedBox(height: 16),
        MDialogPrimaryButton(
          label: isQuota ? 'افزایش سهمیه' : 'مشاهده پلن‌ها',
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(height: 10),
        const MDialogSecondaryButton(label: 'بعداً'),
      ],
    );
  }
}
