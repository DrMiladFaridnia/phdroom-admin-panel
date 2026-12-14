// lib/app/services/services/commerce/commerce_error_handler.dart
// هندلر مشترک خطاهای Commerce مشتری (§37/#38) — بر اساس کد ماشین‌خوان بک‌اند،
// نه Parse پیام. صفحات try/catch پراکنده نمی‌نویسند.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/money_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

enum CommerceErrorKind {
  none,
  subscriptionGate, // SUBSCRIPTION_REQUIRED / FEATURE_NOT_AVAILABLE / سوییچ‌های خریدنی
  subscriptionExpired,
  quotaExceeded, // SUBSCRIPTION_QUOTA_EXCEEDED / LIMIT
  cooldown, // SUBSCRIPTION_COOLDOWN — سهمیه هست، فاصلهٔ «هر N روز» نگذشته
  testPurchase, // TEST_PURCHASE_REQUIRED — خودِ آزمون نخریده شده (نه قفل اشتراک)
  scopeDenied, // پلن/منطقه/مرکز خارج از دامنهٔ خرید
  autoRenewDenied, // AUTO_RENEW_*
  upgradeNotAllowed,
  walletInsufficient,
  discountInvalid,
  orderExpired,
  paymentFailed,
  wheelLimit,
  budgetBlock, // CAMPAIGN_BUDGET_* / WHEEL_SEGMENT_UNCAPPED — بلوک بودجهٔ مرکز/منطقه
  throttled,
  network,
  generic,
}

abstract final class CommerceErrorHandler {
  CommerceErrorHandler._();

  static CommerceErrorKind kindOf(String code) {
    switch (code) {
      case 'SUBSCRIPTION_REQUIRED':
      case 'FEATURE_NOT_AVAILABLE':
      case 'FEATURE_KEY_INVALID':
      case 'PROFILE_PHOTO_NOT_GRANTED':
      case 'FULL_PROFILE_NOT_GRANTED':
      case 'CERTIFICATE_NOT_GRANTED':
      case 'CERTIFICATE_NOT_AVAILABLE':
        return CommerceErrorKind.subscriptionGate;
      case 'SUBSCRIPTION_EXPIRED':
        return CommerceErrorKind.subscriptionExpired;
      case 'SUBSCRIPTION_QUOTA_EXCEEDED':
      case 'SUBSCRIPTION_LIMIT_EXCEEDED':
      case 'SMS_QUOTA_EXCEEDED':
      case 'EXAM_REPORT_QUOTA_EXCEEDED':
      case 'AI_CHAT_QUOTA_EXCEEDED':
      case 'AI_COMPARE_QUOTA_EXCEEDED':
      case 'WHEEL_SPIN_QUOTA_EXCEEDED':
      case 'SEAT_CAPACITY_EXCEEDED':
      case 'ROLE_CAPACITY_EXCEEDED':
      case 'APPLICANT_CAPACITY_EXCEEDED':
      case 'CASE_CAPACITY_EXCEEDED':
      case 'CENTER_CAPACITY_EXCEEDED':
      case 'FILE_SIZE_LIMIT_EXCEEDED':
        return CommerceErrorKind.quotaExceeded;
      case 'SUBSCRIPTION_COOLDOWN':
        return CommerceErrorKind.cooldown;
      case 'TEST_PURCHASE_REQUIRED':
        return CommerceErrorKind.testPurchase;
      case 'SUBSCRIPTION_OUT_OF_SCOPE':
      case 'REGION_OUT_OF_SCOPE':
      case 'CENTER_FORBIDDEN':
        return CommerceErrorKind.scopeDenied;
      case 'AUTO_RENEW_FIELD_REQUIRED':
      case 'AUTO_RENEW_NOT_ALLOWED':
      case 'AUTO_RENEW_NOT_AVAILABLE':
        return CommerceErrorKind.autoRenewDenied;
      case 'SUBSCRIPTION_UPGRADE_NOT_ALLOWED':
      case 'SUBSCRIPTION_DOWNGRADE_NOT_ALLOWED':
      case 'SUBSCRIPTION_SAME_PLAN_NOT_ALLOWED':
      case 'SUBSCRIPTION_TARGET_PLAN_INVALID':
      case 'SUBSCRIPTION_TARGET_PLAN_INACTIVE':
      case 'SUBSCRIPTION_ALREADY_UPGRADED':
      case 'SUBSCRIPTION_UPGRADE_IN_PROGRESS':
      case 'SUBSCRIPTION_UPGRADE_PAYMENT_REQUIRED':
      case 'SUBSCRIPTION_NOT_RENEWABLE':
      case 'ADDON_INCOMPATIBLE':
      case 'ADDON_NO_BASE':
        return CommerceErrorKind.upgradeNotAllowed;
      case 'WALLET_INSUFFICIENT_BALANCE':
      case 'WALLET_BLOCKED':
      case 'WALLET_HOLD_FAILED':
      case 'WALLET_INVALID_AMOUNT':
        return CommerceErrorKind.walletInsufficient;
      case 'WALLET_NOT_FOUND':
      case 'WALLET_OWNER_INVALID':
      case 'WALLET_STATUS_TRANSITION_INVALID':
      case 'WALLET_CLOSE_NONZERO_BALANCE':
      case 'WALLET_TOPUP_LIMIT_EXCEEDED':
      case 'WALLET_REVERSAL_NOT_ALLOWED':
      case 'WALLET_RELEASE_FAILED':
        return CommerceErrorKind.generic;
      case 'DISCOUNT_INVALID':
      case 'DISCOUNT_EXPIRED':
      case 'DISCOUNT_NOT_STARTED':
      case 'DISCOUNT_MIN_ORDER':
      case 'DISCOUNT_TARGET_MISMATCH':
      case 'DISCOUNT_USAGE_LIMIT_REACHED':
      case 'DISCOUNT_CUSTOMER_LIMIT':
      case 'DISCOUNT_NOT_FIRST_PURCHASE':
      case 'DISCOUNT_STACK_NOT_ALLOWED':
      case 'DISCOUNT_SCOPE':
      case 'DISCOUNT_RULES':
        return CommerceErrorKind.discountInvalid;
      case 'ORDER_EXPIRED':
        return CommerceErrorKind.orderExpired;
      case 'PAYMENT_VERIFY_FAILED':
      case 'PAYMENT_AMOUNT_MISMATCH':
      case 'PAYMENT_GATEWAY_NOT_AVAILABLE':
      case 'PAYMENT_GATEWAY_NOT_CONFIGURED':
      case 'PAYMENT_GATEWAY_ERROR':
      case 'PAYMENT_DUPLICATE_TRANSACTION':
        return CommerceErrorKind.paymentFailed;
      case 'WHEEL_SPIN_LIMIT_REACHED':
      case 'WHEEL_DAILY_LIMIT_REACHED':
      case 'WHEEL_NOT_ACTIVE':
      case 'WHEEL_NOT_STARTED':
      case 'WHEEL_ENDED':
      case 'WHEEL_NO_INVENTORY':
      case 'WHEEL_CUSTOMER_REQUIRED':
        return CommerceErrorKind.wheelLimit;
      case 'CAMPAIGN_BUDGET_REQUIRED':
      case 'CAMPAIGN_BUDGET_OWNER_REQUIRED':
      case 'CAMPAIGN_BUDGET_OWNER_LOCKED':
      case 'WHEEL_SEGMENT_UNCAPPED':
        return CommerceErrorKind.budgetBlock;
      case 'NETWORK_TIMEOUT':
      case 'NETWORK_UNREACHABLE':
        return CommerceErrorKind.network;
      default:
        return CommerceErrorKind.generic;
    }
  }

  /// پیام فارسی پیش‌فرض بر اساس کد (پیام سرور در اولویت است؛ این fallback).
  static String fallbackMessage(String code) {
    if (code == 'PERMISSION_DENIED') {
      return 'نشست شما منقضی شده است؛ برای ادامه، دوباره وارد شوید.';
    }
    switch (kindOf(code)) {
      case CommerceErrorKind.subscriptionGate:
        return 'این قابلیت در اشتراک فعلی شما فعال نیست.';
      case CommerceErrorKind.subscriptionExpired:
        return 'اشتراک شما منقضی شده است.';
      case CommerceErrorKind.quotaExceeded:
        return 'سهمیه شما به پایان رسیده است.';
      case CommerceErrorKind.cooldown:
        return 'فاصلهٔ مجاز میان دو مصرف هنوز گذشته است.';
      case CommerceErrorKind.testPurchase:
        return 'برای شرکت در این آزمون، آن را بخرید یا در اشتراک مرکز فعال کنید.';
      case CommerceErrorKind.scopeDenied:
        return 'این سرویس برای مرکز یا موسسهٔ شما عرضه نمی‌شود.';
      case CommerceErrorKind.autoRenewDenied:
        return 'تنظیم تمدید خودکار برای این اشتراک ممکن نیست.';
      case CommerceErrorKind.upgradeNotAllowed:
        return 'امکان ارتقا با این شرایط وجود ندارد.';
      case CommerceErrorKind.walletInsufficient:
        return 'موجودی کیف‌پول کافی نیست.';
      case CommerceErrorKind.discountInvalid:
        return 'کد تخفیف نامعتبر یا منقضی شده است.';
      case CommerceErrorKind.orderExpired:
        return 'مهلت پرداخت این سفارش به پایان رسیده است.';
      case CommerceErrorKind.paymentFailed:
        return 'پرداخت ناموفق بود.';
      case CommerceErrorKind.wheelLimit:
        return 'شانس چرخش شما به پایان رسیده است.';
      case CommerceErrorKind.budgetBlock:
        return 'بودجهٔ ریالی باید روی کیف‌پول مرکز یا موسسه بلوک شود.';
      case CommerceErrorKind.network:
        return 'ارتباط با سرور برقرار نشد. دوباره تلاش کنید.';
      case CommerceErrorKind.throttled:
        return 'تعداد درخواست‌ها زیاد است؛ کمی صبر کنید.';
      case CommerceErrorKind.generic:
      case CommerceErrorKind.none:
        return 'خطایی رخ داد. لطفاً دوباره تلاش کنید.';
    }
  }

  /// پیام نهایی نمایشی: پیام سرور اگر معنادار بود، وگرنه fallback کد.
  static String messageFor(CommerceApiException e) {
    final server = e.message.trim();
    if (isDisplayable(server) && !server.contains('خطای غیرمنتظره')) {
      return server;
    }
    return fallbackMessage(e.code);
  }

  static CommerceErrorKind kindFor(CommerceApiException e) => kindOf(e.code);

  /// فاصلهٔ مبلغ بلوک تا موجودی قابل استفاده — از `details` همان
  /// WALLET_HOLD_FAILED؛ متن خالی یعنی جزئیاتی در کار نبود.
  static String holdGapText(Map<String, dynamic>? details) {
    final requested = int.tryParse('${details?['requested']}');
    final available = int.tryParse('${details?['available']}');
    if (requested == null || available == null) return '';
    return '${MoneyHelper.toman(requested)} لازم · قابل استفاده: '
        '${MoneyHelper.toman(available)}';
  }

  static String holdGapOf(CommerceApiException e) => holdGapText(e.details);

  /// آیا این خطا باید گیت اشتراک را باز کند (به‌جای پیام خطای خشک)؟ §57
  static bool isGateKind(CommerceErrorKind kind) =>
      kind == CommerceErrorKind.subscriptionGate ||
      kind == CommerceErrorKind.quotaExceeded ||
      kind == CommerceErrorKind.cooldown ||
      kind == CommerceErrorKind.subscriptionExpired ||
      kind == CommerceErrorKind.testPurchase;

  static bool isGateCode(String code) => isGateKind(kindOf(code));

  /// کد ماشین‌خوان از یک DioException خام — برای endpointهایی که سرویس
  /// Commerce دور نمی‌زنند (مثل ثبت نتیجهٔ آزمون) و فقط ApiError می‌گیرند.
  static String codeFrom(DioException e) {
    final apiError = e.error is ApiError ? e.error as ApiError : null;
    final raw = apiError?.errors?['code'] ??
        (apiError?.data is Map ? (apiError!.data as Map)['code'] : null);
    if (raw is String) return raw;
    if (raw is List && raw.isNotEmpty && raw.first is String) {
      return raw.first as String;
    }
    return '';
  }

  /// آیا رشته یک کد ماشین‌خوان است (نه پیامی که کاربر باید بخواند)؟
  static bool isMachineCode(String text) =>
      RegExp(r'^[A-Z][A-Z0-9_]{2,}$').hasMatch(text.trim());

  /// آیا این مقدار واقعاً پیام خواناست؟
  ///
  /// ساختار فنی هرگز روی صفحه نمی‌نشیند: dict/listِ سریالایز‌شده (repr خطای
  /// JWT با `ErrorDetail(...)`) و کد ماشین‌خوان. در این حالت پیام پیش‌فرضِ کد
  /// جایگزین می‌شود.
  static bool isDisplayable(Object? value) {
    if (value is! String) return false;
    final text = value.trim();
    if (text.isEmpty || isMachineCode(text)) return false;
    if (text.contains('ErrorDetail') || text.contains('token_not_valid')) {
      return false;
    }
    if (text.contains('{') || text.contains('}') || text.contains('[')) {
      return false;
    }
    return true;
  }

  /// پیام توست از پاکت سرویس‌های ادمین (`message` + `errors`).
  ///
  /// بک‌اند کد را در `errors.code` و متن فارسی را در `message` می‌فرستد؛
  /// حلقهٔ «اولین رشته» همان کد انگلیسی را روی صفحه می‌آورد. ترتیب:
  /// خطای فیلدیِ خوانا (تکراری بودن نام و…) ← پیام سرور ← ترجمهٔ کد.
  static String formErrorText(
    Object? message,
    Object? errors, {
    required String fallback,
  }) {
    final field = _firstFieldError(errors);
    if (field.isNotEmpty) return field;
    if (isDisplayable(message)) return (message as String).trim();
    final code = errors is Map ? (errors['code']?.toString() ?? '') : '';
    if (code.isNotEmpty) return fallbackMessage(code);
    return fallback;
  }

  static String _firstFieldError(Object? errors) {
    if (errors is! Map) return '';
    final name = errors['name'];
    if (name is List && name.isNotEmpty && isDisplayable(name.first)) {
      return (name.first as String).trim();
    }
    for (final entry in errors.entries) {
      if (entry.key == 'code') continue;
      final value = entry.value;
      if (value is List && value.isNotEmpty) {
        if (isDisplayable(value.first)) return (value.first as String).trim();
      } else if (value is Map) {
        final nested = _firstFieldError(value);
        if (nested.isNotEmpty) return nested;
      } else if (isDisplayable(value)) {
        return (value as String).trim();
      }
    }
    return '';
  }

  /// زمان آزادشدن بعدی مصرف — بک‌اند آن را در `details` همان
  /// SUBSCRIPTION_COOLDOWN می‌فرستد (از آخرین مصرف واقعی حساب می‌شود).
  static DateTime? nextAvailableAt(CommerceApiException e) =>
      nextAvailableIn(e.details);

  /// همان مقدار از یک پاسخ خام (`errors`) — برای سرویس‌هایی که map برمی‌گردانند.
  /// `retry_after_seconds` دقیق‌تر است (ساعت سرور وسط کار نیست).
  static DateTime? nextAvailableIn(Map<String, dynamic>? details) {
    if (details == null) return null;
    final seconds = int.tryParse('${details['retry_after_seconds']}');
    if (seconds != null && seconds > 0) {
      return DateTime.now().add(Duration(seconds: seconds));
    }
    final raw = details['next_available_at'];
    return raw == null ? null : DateTime.tryParse(raw.toString());
  }

  /// برچسب کوتاه زمانِ باقیمانده برای شمارش معکوس گیت‌ها.
  static String durationText(Duration d) {
    if (d.isNegative) return 'هم‌اکنون';
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    if (days > 0) {
      return hours > 0
          ? '${NumberHelper.toPersian(days)} روز و ${NumberHelper.toPersian(hours)} ساعت'
          : '${NumberHelper.toPersian(days)} روز';
    }
    if (hours > 0) {
      return minutes > 0
          ? '${NumberHelper.toPersian(hours)} ساعت و ${NumberHelper.toPersian(minutes)} دقیقه'
          : '${NumberHelper.toPersian(hours)} ساعت';
    }
    return minutes > 0
        ? '${NumberHelper.toPersian(minutes)} دقیقه'
        : 'کمتر از یک دقیقه';
  }

  static bool isThrottle(Object e) =>
      e is CommerceApiException && e.statusCode == 429;

  /// پیام فارسی + اجازهٔ تلاش مجدد برای فراخوان‌های هوش مصنوعی.
  ///
  /// گیت‌ها (سهمیه تمام، فاصلهٔ زمانی، اشتراک لازم/منقضی) با تکرار درخواست
  /// حل نمی‌شوند — سرور هر بار همان پاسخ را می‌دهد، پس چرخهٔ بی‌پایان
  /// «در حال تلاش مجدد…» باید همان‌جا قطع شود.
  static ({String message, bool retry}) aiRetryFor(Object error) {
    if (error is! DioException) {
      return (message: fallbackMessage(''), retry: true);
    }
    final code = codeFrom(error);
    final server = error.response?.data is Map
        ? (error.response!.data as Map)['message']?.toString().trim() ?? ''
        : '';
    if (code.isNotEmpty && isGateCode(code)) {
      return (
        message: server.isNotEmpty ? server : fallbackMessage(code),
        retry: false,
      );
    }
    return (message: fallbackMessage(code), retry: true);
  }
}

/// Wrap یک اکشن: CommerceApiException را به (kind, message) تبدیل می‌کند.
/// برای استفاده در providerها / try/catch‌های متمرکز.
class CommerceFailure {
  final CommerceErrorKind kind;
  final String code;
  final String message;

  const CommerceFailure(this.kind, this.code, this.message);

  factory CommerceFailure.from(Object e) {
    if (e is CommerceApiException) {
      return CommerceFailure(
        CommerceErrorHandler.kindOf(e.code),
        e.code,
        CommerceErrorHandler.messageFor(e),
      );
    }
    return const CommerceFailure(
      CommerceErrorKind.generic,
      'UNKNOWN',
      'خطایی رخ داد. لطفاً دوباره تلاش کنید.',
    );
  }
}
