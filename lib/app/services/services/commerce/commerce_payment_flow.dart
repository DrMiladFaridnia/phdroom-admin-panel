// lib/app/services/services/commerce/commerce_payment_flow.dart
// جریان مشترک پرداخت Commerce: launch درگاه (URL سرور) → Verify با polling
// وضعیت پرداخت از بک‌اند → دیالوگ موفقیت/ناموفق/در‌حال‌بررسی.
// هیچ "موفق" قطعی سمت فرانت تعیین نمی‌شود (§19/#46/#62/#63).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

enum PayOutcome { success, failed, pendingReview, cancelled }

class PayFlowResult {
  final PayOutcome outcome;
  final PaymentStatusModel? status;
  final String message;

  const PayFlowResult(this.outcome, {this.status, this.message = ''});

  bool get isPaid => outcome == PayOutcome.success;
}

abstract final class CommercePaymentFlow {
  CommercePaymentFlow._();

  static final CustomerOrderService _orders = CustomerOrderService();

  /// paymentId/paymentUrl از پاسخ سرور (order create / purchase / topup / upgrade).
  /// اگر پرداخت لازم نبوده (کاملاً wallet/credit) → success بدون UI.
  static Future<PayFlowResult> pay({
    required BuildContext context,
    int? paymentId,
    String paymentUrl = '',
    String title = 'پرداخت',
    int amount = 0,
    Duration pollInterval = const Duration(seconds: 3),
    int maxPolls = 40,
  }) async {
    if (paymentId == null && paymentUrl.isEmpty) {
      return const PayFlowResult(PayOutcome.success);
    }
    if (!context.mounted) return const PayFlowResult(PayOutcome.failed);

    final outcome = await showMobileDialog<PayFlowResult>(
      context,
      _PaymentWaitSheet(
        paymentId: paymentId,
        paymentUrl: paymentUrl,
        title: title,
        amount: amount,
        pollInterval: pollInterval,
        maxPolls: maxPolls,
      ),
    );
    return outcome ?? const PayFlowResult(PayOutcome.cancelled);
  }

  /// وضعیت پرداخت بدون UI — سرور مرجع است.
  static Future<PaymentStatusModel?> statusOf(int paymentId) async {
    try {
      return await _orders.paymentStatus(paymentId);
    } catch (_) {
      return null;
    }
  }

  /// مسیر صفحهٔ نتیجه/رسید (deep-link پذیرا در app_routes).
  static const receiptRoutePath =
      '/customer-dashboard/purchase-receipt-mobile';

  /// §74 — نشانی‌ای که درگاه پس از تأیید مرورگر را به آن بازمی‌گرداند.
  /// فقط روی وب معنا دارد: آنجا درگاه در تب دیگری باز می‌شود و polling
  /// دیالوگ دیگر کاربر را به نتیجه نمی‌رساند.
  static String? gatewayReturnUrl() {
    if (!kIsWeb) return null;
    try {
      final base = Uri.base;
      final path = base.path;
      // اپ روی jana.center زیر /app/ سرو می‌شود؛ origin به‌تنهایی
      // بازگشت درگاه را به ۴۰۴ بیرون از اپ می‌برد.
      final prefix = (path == '/app' || path.startsWith('/app/')) ? '/app' : '';
      return '${base.origin}$prefix$receiptRoutePath';
    } catch (_) {
      return null;
    }
  }

  /// آدرس درگاه را به URL قابل‌بازکردن تبدیل می‌کند.
  ///
  /// صفحهٔ ساندباکس روی همان میزبان API سرو می‌شود و به‌صورت
  /// ریشه-نسبی (`/sandbox/gateway/53/`) می‌آید؛ اگر همان‌طور launch شود
  /// مرورگر/دستگاه آن را به سرور اشتباه (یا هیچ) می‌برد. با resolution
  /// روی `baseUrl`، LAN/پورت/تونل هر چه باشد درست باز می‌شود. درگاه
  /// واقعی URL کامل می‌دهد و دست‌نخورده رد می‌شود.
  static Uri? gatewayUri(String rawUrl) {
    if (rawUrl.isEmpty) return null;
    final parsed = Uri.tryParse(rawUrl);
    if (parsed == null) return null;
    if (parsed.hasScheme) return parsed;
    final base = Uri.tryParse(ApiClient().dio.options.baseUrl);
    return base == null ? parsed : base.resolve(rawUrl);
  }
}

/// دیالوگ مشترک نتیجه عملیات (پرداخت/ارتقا/شارژ/خرید) — §61/#71.
/// pop‌ها با rootNavigator: شیت روی ریشهٔ Navigator باز می‌شود، اما context
/// caller ممکن است زیر Navigator داخلی شل‌روت باشد؛ pop معمولی همان صفحه را
/// می‌بندد (صفحهٔ سفید) و شیت باز می‌ماند.
Future<T?> showCommerceResultSheet<T>({
  required BuildContext context,
  required String title,
  required String message,
  bool failed = false,
  bool pending = false,
  String primaryLabel = 'باشه',
  String? secondaryLabel,
  Widget Function(BuildContext context)? extra,
}) {
  return showMobileDialog<T>(
    context,
    MobileDialogSheet(
      headerIcon: failed
          ? Icons.error_outline_rounded
          : pending
              ? Icons.hourglass_top_rounded
              : Icons.check_circle_outline_rounded,
      title: title,
      subtitle: message,
      children: [
        const SizedBox(height: 10),
        Center(
          child: failed
              ? const Icon(Icons.cancel_presentation_rounded,
                  size: 64, color: MDialogs.red)
              : pending
                  ? const Icon(Icons.schedule_rounded,
                      size: 64, color: MDialogs.orange)
                  : const MDialogCircleCheck(size: 64),
        ),
        if (extra != null) ...[const SizedBox(height: 16), extra(context)],
        const SizedBox(height: 18),
        MDialogPrimaryButton(
          label: primaryLabel,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(),
        ),
        if (secondaryLabel != null) ...[
          const SizedBox(height: 10),
          MDialogSecondaryButton(
            label: secondaryLabel,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
        const SizedBox(height: 8),
      ],
    ),
  );
}

class _PaymentWaitSheet extends StatefulWidget {
  const _PaymentWaitSheet({
    required this.paymentId,
    required this.paymentUrl,
    required this.title,
    required this.amount,
    required this.pollInterval,
    required this.maxPolls,
  });

  final int? paymentId;
  final String paymentUrl;
  final String title;
  final int amount;
  final Duration pollInterval;
  final int maxPolls;

  @override
  State<_PaymentWaitSheet> createState() => _PaymentWaitSheetState();
}

class _PaymentWaitSheetState extends State<_PaymentWaitSheet> {
  Timer? _timer;
  int _polls = 0;
  bool _launching = false;
  bool _checkPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openGateway());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openGateway() async {
    if (widget.paymentUrl.isEmpty) {
      // سرور URL درگاه نداده (خطای درگاه/آدرس خالی) — بدون polling این
      // دیالوگ تا ابد-spinner می‌ماند و صفحهٔ Checkout قفل می‌شود.
      _startPolling();
      return;
    }
    if (_launching) return;
    setState(() => _launching = true);
    try {
      final uri = CommercePaymentFlow.gatewayUri(widget.paymentUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // کاربر می‌تواند دوباره درگاه را باز کند.
    }
    if (mounted) {
      setState(() => _launching = false);
      _startPolling();
    }
  }

  void _startPolling() {
    _timer?.cancel();
    if (widget.paymentId == null) return;
    _timer = Timer.periodic(widget.pollInterval, (_) async {
      _polls++;
      await _recheck(finalFallback: _polls > widget.maxPolls);
    });
  }

  Future<void> _recheck({bool finalFallback = false}) async {
    final id = widget.paymentId;
    if (id == null || _checkPending) return;
    setState(() => _checkPending = true);
    final st = await CommercePaymentFlow.statusOf(id);
    if (!mounted) return;
    if (mounted) setState(() => _checkPending = false);
    if (st == null) {
      if (finalFallback) {
        _timer?.cancel();
        Navigator.of(context).pop(const PayFlowResult(
          PayOutcome.pendingReview,
          message: 'پرداخت شما دریافت شده و در حال بررسی است.',
        ));
      }
      return;
    }
    if (st.isPaid) {
      _timer?.cancel();
      Navigator.of(context).pop(PayFlowResult(PayOutcome.success, status: st));
    } else if (st.isFailed) {
      _timer?.cancel();
      Navigator.of(context)
          .pop(PayFlowResult(PayOutcome.failed, status: st));
    } else if (finalFallback) {
      _timer?.cancel();
      Navigator.of(context).pop(PayFlowResult(
        PayOutcome.pendingReview,
        status: st,
        message: 'پرداخت شما دریافت شده و در حال بررسی است.',
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final amountText =
        widget.amount > 0 ? '${widget.amount.toPersianWithComma} تومان' : '';
    return MobileDialogSheet(
      headerIcon: Icons.credit_card_rounded,
      title: widget.title,
      subtitle: amountText.isEmpty ? null : 'مبلغ قابل پرداخت: $amountText',
      children: [
        const SizedBox(height: 8),
        const MDialogSecurityNote(
          text: 'پس از پرداخت، وضعیت به‌صورت خودکار از سرور بررسی می‌شود.',
        ),
        const SizedBox(height: 16),
        Center(
          child: SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: MDialogs.blueAction,
            ),
          ),
        ),
        const SizedBox(height: 20),
        MDialogPrimaryButton(
          label: 'پرداخت را انجام دادم',
          onPressed: () {
            _timer?.cancel();
            _recheck(finalFallback: true);
          },
        ),
        const SizedBox(height: 10),
        MDialogSecondaryButton(
          label: 'بازگشت',
          onPressed: () =>
              Navigator.of(context).pop(const PayFlowResult(PayOutcome.cancelled)),
        ),
        const SizedBox(height: 8),
        if (widget.paymentUrl.isNotEmpty)
          TextButton(
            onPressed: _launching ? null : _openGateway,
            child: Text(
              'بازکردن مجدد درگاه پرداخت',
              style: const TextStyle(
                fontFamily: MDialogs.font,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MDialogs.blueAction,
              ),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
