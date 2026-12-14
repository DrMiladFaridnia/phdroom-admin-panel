// lib/app/widgets/mobile_states/mobile_states.dart
// سه حالت مشترک صفحات موبایل مشتری (§39) — یک‌بار ساخته می‌شود، همه‌جا استفاده.

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/money_helper.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/hatef_empty_art.dart';

export 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/hatef_empty_art.dart';

class MobileLoadingState extends StatelessWidget {
  const MobileLoadingState({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: context.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message ?? 'در حال بارگذاری…',
            style: TextStyle(
              fontFamily: MDialogs.font,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class MobileEmptyState extends StatelessWidget {
  const MobileEmptyState({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    this.kind,
    this.illustration,
  }) : assert(
          icon != null || kind != null || illustration != null,
          'MobileEmptyState نیاز به icon یا kind یا illustration دارد',
        );

  final IconData? icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  /// تصویر تم‌دار خالی‌بودن؛ اولویت با [illustration] است.
  final HatefEmptyKind? kind;

  /// مسیر asset سفارشی؛ اگر نباشد از [kind] استفاده می‌شود.
  final String? illustration;

  String? get _artPath {
    if (illustration != null && illustration!.isNotEmpty) return illustration;
    if (kind != null) return HatefEmptyArt.asset(kind!);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final art = _artPath;
    // چیدمان شبیه دیجی‌کالا: عنوان → اکشن → تصویر شفاف بزرگ
    final size = compact ? 160.0 : 240.0;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 28,
          vertical: compact ? 18 : 44,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: MDialogs.font,
                fontSize: compact ? 15 : 18,
                fontWeight: FontWeight.w700,
                color: context.onSurface,
                height: 1.5,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: MDialogs.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: context.onSurfaceVariant,
                  height: 1.7,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: context.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontFamily: MDialogs.font,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            SizedBox(height: compact ? 18 : 28),
            if (art != null)
              SmartImage.asset(
                art,
                width: size,
                height: size,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => _iconFallback(context),
              )
            else
              _iconFallback(context),
          ],
        ),
      ),
    );
  }

  Widget _iconFallback(BuildContext context) {
    return Container(
      width: compact ? 52 : 72,
      height: compact ? 52 : 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.surfaceContainerLow,
      ),
      child: Icon(
        icon ?? IconsaxPlusLinear.box_1,
        size: compact ? 24 : 32,
        color: context.onSurfaceVariant,
      ),
    );
  }
}

class MobileErrorState extends StatelessWidget {
  const MobileErrorState({
    super.key,
    required this.message,
    this.code = '',
    this.onRetry,
    this.retryLabel = 'تلاش مجدد',
    this.compact = false,
  });

  final String message;
  final String code;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return MobileEmptyState(
      kind: HatefEmptyKind.error,
      icon: IconsaxPlusLinear.security_safe,
      title: 'خطا در دریافت اطلاعات',
      subtitle: message,
      actionLabel: onRetry == null ? null : retryLabel,
      onAction: onRetry,
      compact: compact,
    );
  }
}

/// بجِ وضعیت مشترک (§70) — Active/Trial/Grace/Expired/Paid/Pending/Failed/Refunded…
class MobileStatusBadge extends StatelessWidget {
  const MobileStatusBadge({super.key, required this.status, this.fallbackLabel});

  /// status خام بک‌اند (ACTIVE, PAID, …)
  final String status;
  final String? fallbackLabel;

  static const Map<String, (String, Color, Color)> _map = {
    'ACTIVE': ('فعال', Color(0xFF08764B), Color(0xFFE5F6EE)),
    'TRIAL': ('دوره آزمایشی', Color(0xFF0B5ED7), Color(0xFFEAF2FF)),
    'GRACE': ('مهلت تمدید', Color(0xFFB25E09), Color(0xFFFFF3E0)),
    'PENDING': ('در انتظار', Color(0xFFB25E09), Color(0xFFFFF3E0)),
    'AWAITING_PAYMENT': ('در انتظار پرداخت', Color(0xFFB25E09), Color(0xFFFFF3E0)),
    'PAID': ('پرداخت‌شده', Color(0xFF08764B), Color(0xFFE5F6EE)),
    'SUCCESS': ('موفق', Color(0xFF08764B), Color(0xFFE5F6EE)),
    'GRANTED': ('اعطا شده', Color(0xFF08764B), Color(0xFFE5F6EE)),
    'COMPLETED': ('تکمیل شده', Color(0xFF08764B), Color(0xFFE5F6EE)),
    'EXPIRED': ('منقضی', Color(0xFF8A3033), Color(0xFFFDECEC)),
    'CANCELLED': ('لغوشده', Color(0xFF8A3033), Color(0xFFFDECEC)),
    'FAILED': ('ناموفق', Color(0xFF8A3033), Color(0xFFFDECEC)),
    'REFUNDED': ('بازگشت وجه', Color(0xFF5A2FA0), Color(0xFFF3EDFB)),
    'PARTIALLY_REFUNDED': ('بازگشت جزئی', Color(0xFF5A2FA0), Color(0xFFF3EDFB)),
    'BLOCKED': ('مسدود', Color(0xFF8A3033), Color(0xFFFDECEC)),
    'SUSPENDED': ('معلق', Color(0xFFB25E09), Color(0xFFFFF3E0)),
  };

  @override
  Widget build(BuildContext context) {
    final entry = _map[status.toUpperCase()];
    return MDialogPill(
      text: entry?.$1 ?? fallbackLabel ?? status,
      color: entry?.$2 ?? context.onSurfaceVariant,
      background: entry?.$3 ?? context.surfaceContainerLow,
      fontSize: 11.5,
    );
  }
}

/// کارت مبلغ مشترک برای هدرهای موبایل.
Widget mobileMoneyRow({
  required BuildContext context,
  required String label,
  required num amount,
  Color? color,
  bool emphasize = false,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: TextStyle(
          fontFamily: MDialogs.font,
          fontSize: 13.5,
          fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
          color: context.onSurfaceVariant,
        ),
      ),
      Text(
        MoneyHelper.toman(amount),
        style: TextStyle(
          fontFamily: MDialogs.font,
          fontSize: emphasize ? 16 : 14,
          fontWeight: FontWeight.w700,
          color: color ?? context.onSurface,
        ),
      ),
    ],
  );
}
