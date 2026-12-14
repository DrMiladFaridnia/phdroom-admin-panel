// lib/app/widgets/commerce_admin/commerce_admin_shared.dart
// اجزای مشترک پنل Commerce: Badge وضعیت، فرمت پول/تاریخ، منوی عملیات ردیف،
// هندلر خطای مشترک (Â§45/#46/#48/#49/#50/#51). هیچ صفحه/ویجت این‌ها را
// دست‌ساز تکرار نمی‌کند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

// ============================================================
// فرمت‌ها
// ============================================================
class CommerceFormat {
  /// مبلغ به تومان با ارقام فارسی â€” ۲٬۴۰۰٬۰۰۰ تومان
  static String money(num? amount, {bool withUnit = true}) {
    final value = amount ?? 0;
    final txt = NumberHelper.toPersianWithComma(value);
    return withUnit ? '$txt تومان' : txt;
  }

  /// تاریخ شمسی؛ null â†’ خط تیره
  static String date(DateTime? d) {
    if (d == null) return 'â€”';
    final local = d.toLocal();
    return DateHelper.toPersianDateShort(local);
  }

  static String dateTime(DateTime? d) {
    if (d == null) return '—';
    final local = d.toLocal();
    return '${DateHelper.toPersianDateShort(local)} - ${DateHelper.toPersianTime(local)}';
  }

  static String time(DateTime? d) {
    if (d == null) return '—';
    return DateHelper.toPersianTime(d.toLocal());
  }

  /// عدد سهمیه (ممکن است اعشاری باشد) â€” ارقام فارسی
  static String qty(num? v, {bool unlimited = false}) {
    if (unlimited) return 'âˆž نامحدود';
    if (v == null) return 'â€”';
    if (v == v.roundToDouble() || v is int) {
      return NumberHelper.toPersian(v.toInt());
    }
    return v.toString().toPersianNumber;
  }

  static String code(String v) => v; // کدهای لاتین LTR می‌مانند
}

// ============================================================
// Badge وضعیت مشترک (Â§48)
// ============================================================
class CommerceStatusBadge extends StatelessWidget {
  final String status;

  /// برچسب آماده (مثلاً `status_label` سرور). null یعنی از جدول همین‌جا بخوان.
  final String? label;

  const CommerceStatusBadge({super.key, required this.status, this.label});

  static const Map<String, String> _labels = {
    'ACTIVE': 'فعال',
    'INACTIVE': 'غیرفعال',
    'TRIAL': 'آزمایشی',
    'GRACE': 'مهلت',
    'PENDING': 'در انتظار',
    'PROCESSING': 'در حال پردازش',
    'AWAITING_PAYMENT': 'در انتظار پرداخت',
    'PAID': 'پرداخت‌شده',
    'SUCCESSFUL': 'موفق',
    'COMPLETED': 'تکمیل‌شده',
    'WON': 'برنده',
    'GRANTED': 'اهداءشده',
    'APPROVED': 'تأییدشده',
    'SCHEDULED': 'زمان‌بندی‌شده',
    'PUBLISHED': 'منتشرشده',
    'ARCHIVED': 'بایگانی‌شده',
    'DRAFT': 'پیش‌نویس',
    'ISSUED': 'صادرشده',
    'USED': 'مصرف‌شده',
    'REVOKED': 'باطل‌شده',
    'PAUSED': 'متوقف',
    'SUSPENDED': 'معلق',
    'BLOCKED': 'مسدود',
    'CANCELLED': 'لغوشده',
    'EXPIRED': 'منقضی',
    'ENDED': 'پایان‌یافته',
    'UPGRADED': 'ارتقاء‌یافته',
    'FAILED': 'ناموفق',
    'REJECTED': 'ردشده',
    'CLOSED': 'بسته',
    'REVERSED': 'بازگشت‌خورده',
    'REFUNDED': 'بازپرداخت‌شده',
    'PARTIALLY_REFUNDED': 'بازپرداخت جزئی',
    'RETRYING': 'تلاش مجدد',
  };

  /// دسته‌بندی وضعیت → رنگ از پالت تم (با تغییر تم هماهنگ می‌شود).
  static ({Color bg, Color fg}) _resolve(BuildContext context, String status) {
    const success = {
      'ACTIVE', 'PAID', 'SUCCESSFUL', 'COMPLETED', 'GRANTED', 'PUBLISHED',
    };
    const info = {
      'TRIAL', 'WON', 'APPROVED', 'SCHEDULED', 'ISSUED', 'UPGRADED',
    };
    const warning = {
      'GRACE', 'AWAITING_PAYMENT', 'PAUSED', 'RETRYING',
    };
    const error = {
      'REVOKED', 'SUSPENDED', 'BLOCKED', 'FAILED', 'REJECTED', 'REVERSED',
    };
    const refund = {'REFUNDED', 'PARTIALLY_REFUNDED'};
    if (success.contains(status)) {
      return (bg: context.greenStatusContainer, fg: context.greenColor);
    }
    if (info.contains(status)) {
      return (bg: context.blueStatusContainer, fg: context.blueColor);
    }
    if (warning.contains(status)) {
      return (bg: context.orangeContainer, fg: context.orangeColor);
    }
    if (error.contains(status)) {
      return (bg: context.redStatusContainer, fg: context.redColor);
    }
    if (refund.contains(status)) {
      return (bg: context.purpleContainer, fg: context.purpleColor);
    }
    return (bg: context.surfaceContainerHighest, fg: context.onSurfaceVariant);
  }

  /// برچسب فارسی یک وضعیت — برای استفاده خارج از Badge (مثلاً کارت خلاصه).
  static String faLabel(String status) => _labels[status] ?? status;

  @override
  Widget build(BuildContext context) {
    final entry = _resolve(context, status);
    final text = label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: entry.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        (text == null || text.isEmpty)
            ? (_labels[status] ?? status)
            : text,
        style: TextStyle(
          color: entry.fg,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}

// ============================================================
// منوی عملیات ردیف (Â§51)
// ============================================================
class AdminRowAction {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;
  final bool enabled;

  const AdminRowAction({
    required this.label,
    required this.icon,
    this.onTap,
    this.danger = false,
    this.enabled = true,
  });
}

class AdminRowActions extends StatelessWidget {
  final List<AdminRowAction> actions;
  const AdminRowActions({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'عملیات',
      enabled: actions.isNotEmpty,
      offset: const Offset(0, 36),
      itemBuilder: (_) => [
        for (var i = 0; i < actions.length; i++)
          PopupMenuItem<int>(
            enabled: actions[i].enabled && actions[i].onTap != null,
            value: i,
            child: Row(
              children: [
                Icon(
                  actions[i].icon,
                  size: 16,
                  color: actions[i].danger
                      ? const Color(0xFFDC2626)
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  actions[i].label,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: actions[i].danger ? const Color(0xFFDC2626) : null,
                  ),
                ),
              ],
            ),
          ),
      ],
      onSelected: (i) {
        final a = actions[i];
        if (a.enabled) a.onTap?.call();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ============================================================
// هندلر خطای مشترک (Â§45/#46)
// ============================================================
class CommerceErrorHandler {
  /// نمایش toast بر اساس پیام بک‌اند؛ مقدار برگشتی = کد خطا برای رفتار خاص.
  static String show(
    BuildContext context,
    Object error, {
    void Function(String code)? onCode,
  }) {
    final code = error is CommerceApiException ? error.code : 'UNKNOWN';
    final message = error is CommerceApiException
        ? error.message
        : 'خطای ارتباط با سرور';
    if (!context.mounted) return code;
    ToastService().showError(context, message);
    onCode?.call(code);
    return code;
  }

  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;
    ToastService().showSuccess(context, message);
  }
}
