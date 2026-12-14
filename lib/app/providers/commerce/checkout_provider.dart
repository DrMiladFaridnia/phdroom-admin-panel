// lib/app/providers/commerce/checkout_provider.dart
//
// CheckoutProvider — جریان سبد → Preview سرور → Order عمومی → پرداخت.
//
// View → Provider → Service → Backend (هیچ HTTP مستقیم در Widget ندارد).
// تمام مبالغ از Preview سرور خوانده می‌شود؛ Frontend هیچ قیمتی تعیین نمی‌کند.

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

/// نتیجه Preview آیتم — برای highlight کردن آیتم نامعتبر در UI.
enum CheckoutItemStatus { ok, unavailable, purchased }

class CheckoutProvider extends ChangeNotifier {
  CheckoutProvider({CustomerOrderService? service})
      : _orders = service ?? CustomerOrderService();

  final CustomerOrderService _orders;

  List<CommerceCartItem> _cartItems = const [];
  PricingModel? pricing;
  bool isLoading = false;
  bool isSubmitting = false;
  bool loaded = false;

  String coupon = '';

  /// استفاده از کیف پول — بله/خیر؛ مبلغش با [setWalletAmount] تعیین می‌شود.
  bool useWallet = false;

  /// مبلغ درخواستی کاربر؛ null یعنی «همهٔ قابل‌استفادهٔ سرور».
  int? walletRequest;

  /// خطای سطح Preview (نامعتبر بودن یک آیتم/کوپن/wallet)
  String errorMessage = '';
  String errorCode = '';

  /// خطای کوپن به‌صورت inline کنار فیلد کد تخفیف نمایش داده می‌شود؛
  /// pricing قبلی حفظ می‌ماند تا Checkout برای یک کد نامعتبر ناپدید نشود.
  String couponError = '';
  PricingModel? _lastGoodPricing;

  /// وضعیت هر آیتم پس از تلاش Preview (key = "TYPE:ref")
  final Map<String, CheckoutItemStatus> itemStatus = {};

  /// قیمت آیتم‌ها نسبت به سبد تغییر کرده؟ (#54)
  bool priceChanged = false;

  /// سفارش ساخته‌شده برای Retry (Payment fail/cancel — سفارش باقی می‌ماند)
  OrderModel? createdOrder;

  /// درگاه‌های فعال از سرور — فرانت هیچ درگاهی hardcode نمی‌کند (§30/#33).
  List<PaymentMethodModel> paymentMethods = const [];
  String selectedGateway = '';

  CommerceFailure? _lastFailure;


  bool get hasCoupon => coupon.trim().isNotEmpty;
  bool get hasItems => _cartItems.isNotEmpty;
  int get payableOnGateway => pricing?.gatewayAmount ?? 0;
  bool get walletFullyCovers =>
      pricing != null && pricing!.walletAmount > 0 && !pricing!.needsPayment;
  bool get canSubmit =>
      pricing != null && !isLoading && !isSubmitting && _cartItems.isNotEmpty;

  List<OrderItemPayload> get _payloads => _cartItems
      .map((i) => OrderItemPayload(
            itemType: i.itemType,
            referenceId: i.referenceId,
            quantity: 1, // COURSE/TEST واحد‌محورند (#14)
            metadata: i.metadata.isEmpty ? null : i.metadata,
          ))
      .toList();

  // ============================================================
  // 🔄 Preview (Server Source of Truth)
  // ============================================================

  Future<void> start(List<CommerceCartItem> cartItems) async {
    _cartItems = List.of(cartItems);
    // شروع یک نشست Checkout جدید — Order نشست قبلی (اگر پرداخت نشده ماند
    // طبق Policy موجود expire می‌شود) دوباره پرداخت نمی‌شود.
    createdOrder = null;
    errorMessage = '';
    errorCode = '';
    // نشست جدید — snapshot نشست قبلی نباید به این نشست نشت کند.
    couponError = '';
    _lastGoodPricing = null;
    unawaited(_loadMethods());
    await preview();
  }

  /// لیست درگاه‌ها از سرور — خطای آن نباید Checkout را متوقف کند
  /// (در این صورت سرور خودش درگاه پیش‌فرض را انتخاب می‌کند).
  Future<void> _loadMethods() async {
    try {
      final methods = await _orders.paymentMethods();
      if (!_methodsChanged(methods)) return;
      paymentMethods = methods;
      if (selectedGateway.isEmpty ||
          !methods.any((m) => m.code == selectedGateway)) {
        selectedGateway = methods.isEmpty ? '' : methods.first.code;
      }
      notifyListeners();
    } catch (_) {
      // سرویس درگاه‌ها موقتاً در دسترس نیست — silent.
    }
  }

  bool _methodsChanged(List<PaymentMethodModel> methods) {
    if (methods.length != paymentMethods.length) return true;
    for (var i = 0; i < methods.length; i++) {
      if (methods[i].code != paymentMethods[i].code) return true;
    }
    return false;
  }

  void selectGateway(String code) {
    if (selectedGateway == code) return;
    selectedGateway = code;
    notifyListeners();
  }

  Future<void> preview() async {
    if (_cartItems.isEmpty) {
      pricing = null;
      loaded = true;
      notifyListeners();
      return;
    }
    isLoading = true;
    errorMessage = '';
    errorCode = '';
    couponError = '';
    itemStatus.clear();
    notifyListeners();

    final walletAmount = useWallet ? _requestedWalletAmount() : null;
    try {
      var result = await _orders.preview(
        items: _payloads,
        coupon: hasCoupon ? coupon.trim() : null,
        walletAmount: walletAmount,
      );
      // #31 — مبلغ قابل‌استفاده Wallet را Server تعیین می‌کند؛
      // اگر کاربر toggle کرده ولی هنوز مبلغ اعمال نشده، یک Preview دیگر
      // دقیقاً با amount اعلامی سرور می‌گیریم.
      if (useWallet && result.walletUsable > 0 && result.walletAmount == 0) {
        result = await _orders.preview(
          items: _payloads,
          coupon: hasCoupon ? coupon.trim() : null,
          walletAmount: result.walletUsable,
        );
      }
      pricing = result;
      _lastGoodPricing = result;
      priceChanged = result.subtotal != _estimatedSubtotal();
      for (final line in result.items) {
        itemStatus[line.key] = line.available
            ? CheckoutItemStatus.ok
            : CheckoutItemStatus.unavailable;
      }
      loaded = true;
    } on CommerceApiException catch (e) {
      _lastFailure = CommerceFailure.from(e);
      errorCode = e.code;
      // کوپن نامعتبر/منقضی نباید کل Checkout را پنهان کند.
      final discountOnly =
          _lastFailure!.kind == CommerceErrorKind.discountInvalid;
      if (discountOnly) {
        // باگ ۴۵ — قیمت تخفیف‌خورده قبلی را دور بریز و بدون کوپن دوباره قیمت بگیر.
        coupon = '';
        couponError = _lastFailure!.message;
        errorMessage = '';
        _lastGoodPricing = null;
        try {
          final fresh = await _orders.preview(
            items: _payloads,
            coupon: null,
            walletAmount: walletAmount,
          );
          pricing = fresh;
          _lastGoodPricing = fresh;
          for (final line in fresh.items) {
            itemStatus[line.key] = line.available
                ? CheckoutItemStatus.ok
                : CheckoutItemStatus.unavailable;
          }
          loaded = true;
        } catch (_) {
          pricing = null;
          loaded = false;
          errorMessage = _lastFailure!.message;
        }
      } else {
        errorMessage = _lastFailure!.message;
        _markItemFromError(e);
        pricing = null;
      }
    } catch (e) {
      errorMessage = e is DioException
          ? e.friendlyMessage
          : 'خطا در انجام عملیات';
      errorCode = e is DioException &&
              (e.type == DioExceptionType.connectionError ||
                  e.type == DioExceptionType.connectionTimeout ||
                  e.type == DioExceptionType.receiveTimeout ||
                  e.type == DioExceptionType.sendTimeout)
          ? 'NETWORK'
          : 'OPERATION';
      pricing = null;
    }
    isLoading = false;
    notifyListeners();
  }

  int _requestedWalletAmount() {
    // سقف واقعی را Server می‌گوید (wallet_usable)؛ درخواست کاربر هرگز از آن
    // بالاتر نمی‌رود، چون Backend جعل مبلغ را Reject می‌کند نه silent-cap (§113).
    final usable = pricing?.walletUsable ?? 0;
    final requested = walletRequest ?? usable;
    return requested > usable ? usable : requested;
  }

  /// حداکثر قابل‌استفاده از کیف پول — از آخرین Preview سرور.
  int get walletMax => pricing?.walletUsable ?? 0;

  /// کاربر موجودی کیف پول دارد (حتی اگر هنوز Preview با wallet نیامده باشد).
  bool get hasWalletBalance => walletMax > 0;

  /// مبلغ دلخواه کیف پول (§128 پرداخت ترکیبی) — ۰ یعنی استفاده نکن.
  void setWalletAmount(int amount) {
    if (amount <= 0) {
      if (!useWallet && walletRequest == null) return;
      useWallet = false;
      walletRequest = null;
    } else {
      final requested = amount > walletMax ? walletMax : amount;
      if (useWallet && walletRequest == requested) return;
      useWallet = requested > 0;
      walletRequest = requested > 0 ? requested : null;
    }
    preview();
  }

  int _estimatedSubtotal() =>
      _cartItems.fold(0, (s, i) => s + i.displayPrice * i.quantity);

  /// خطاهای item-محور (COURSE_*/TEST_* با details) را به آیتم سبد وصل می‌کند.
  void _markItemFromError(CommerceApiException e) {
    final details = e.details;
    final type = e.code.startsWith('COURSE')
        ? CommerceCartItem.typeCourse
        : e.code.startsWith('TEST')
            ? CommerceCartItem.typeTest
            : null;
    if (type == null) return;
    final refId = (details?['course_id'] ?? details?['exam_id']) is num
        ? (details!['course_id'] ?? details['exam_id'] as num).toInt()
        : null;
    if (refId == null) {
      final fallStatus = e.code.endsWith('ALREADY_PURCHASED')
          ? CheckoutItemStatus.purchased
          : CheckoutItemStatus.unavailable;
      for (final i in _cartItems.where((i) => i.itemType == type)) {
        itemStatus[i.key] = fallStatus;
      }
      return;
    }
    final status = e.code.endsWith('ALREADY_PURCHASED')
        ? CheckoutItemStatus.purchased
        : CheckoutItemStatus.unavailable;
    itemStatus['$type:$refId'] = status;
  }

  void setWalletToggle(bool value) {
    if (useWallet == value) return;
    useWallet = value;
    if (value) walletRequest = null; // toggle = «همهٔ قابل‌استفاده»
    preview();
  }

  void applyCoupon(String code) {
    coupon = code.trim();
    preview();
  }

  void removeCoupon() {
    if (coupon.isEmpty) return;
    coupon = '';
    preview();
  }

  /// فقط پیام خطای کوپن را کنار فیلد می‌بندد؛ pricing دست‌نخورده می‌ماند.
  void dismissCouponError() {
    if (couponError.isEmpty) return;
    couponError = '';
    notifyListeners();
  }

  void removeItem(CommerceCartItem item) {
    _cartItems = _cartItems
        .where((i) => !(i.itemType == item.itemType && i.referenceId == item.referenceId))
        .toList();
    preview();
  }

  /// حذف بر اساس خط Preview سرور (بدون نیاز به نمونه سبد).
  void removeItemByLine(String itemType, int referenceId) {
    removeItem(
        CommerceCartItem(itemType: itemType, referenceId: referenceId, title: ''));
  }

  // ============================================================
  // 💳 Submit — ساخت Order عمومی + پرداخت (ایمن در برابر double-submit)
  // ============================================================

  Future<CheckoutSubmitResult> submit() async {
    if (isSubmitting) {
      return const CheckoutSubmitResult(
        outcome: CheckoutSubmitOutcome.busy,
        message: 'لطفاً صبر کنید…',
      );
    }
    if (_cartItems.isEmpty) {
      return const CheckoutSubmitResult(
        outcome: CheckoutSubmitOutcome.failed,
        message: 'سبد خرید خالی است.',
      );
    }
    isSubmitting = true;
    errorMessage = '';
    errorCode = '';
    notifyListeners();
    try {
      // اگر Order قبلی ساخته شده و هنوز پرداخت‌نشده است، دوباره Order
      // جدید نمی‌سازیم — همان را پرداخت می‌کنیم (#75/#76).
      var order = createdOrder;
      int? paymentId;
      String paymentUrl = '';
      if (order == null || !order.openStatus) {
        final created = await _orders.create(
          items: _payloads,
          coupon: hasCoupon ? coupon.trim() : null,
          walletAmount: (useWallet && (pricing?.walletAmount ?? 0) > 0)
              ? pricing!.walletAmount
              : null,
          gateway: selectedGateway.isEmpty ? null : selectedGateway,
          returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
        );
        order = created.order;
        paymentId = created.paymentId;
        paymentUrl = created.paymentUrl;
        createdOrder = order;
      } else if (order.openStatus) {
        final pay = await _orders.initiatePayment(
          orderId: order.id,
          gateway: selectedGateway.isEmpty ? null : selectedGateway,
          returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
        );
        paymentId = pay.paymentId;
        paymentUrl = pay.paymentUrl;
      }

      if (paymentId == null && paymentUrl.isEmpty) {
        // پرداخت لازم نیست (کیف‌پول/رایگان) — سرور Order را تکمیل می‌کند.
        isSubmitting = false;
        notifyListeners();
        return CheckoutSubmitResult(
          outcome: CheckoutSubmitOutcome.success,
          order: order,
          message: 'خرید شما با موفقیت انجام شد.',
        );
      }

      isSubmitting = false;
      notifyListeners();
      return CheckoutSubmitResult(
        outcome: CheckoutSubmitOutcome.continuePayment,
        order: order,
        paymentId: paymentId,
        paymentUrl: paymentUrl,
        gatewayAmount: order.payableAmount - (pricing?.walletAmount ?? 0),
      );
    } on CommerceApiException catch (e) {
      _lastFailure = CommerceFailure.from(e);
      errorMessage = _lastFailure!.message;
      errorCode = e.code;
      _markItemFromError(e);
      isSubmitting = false;
      notifyListeners();
      return CheckoutSubmitResult(
        outcome: CheckoutSubmitOutcome.failed,
        message: _lastFailure!.message,
        code: e.code,
      );
    } catch (_) {
      isSubmitting = false;
      notifyListeners();
      return const CheckoutSubmitResult(
        outcome: CheckoutSubmitOutcome.failed,
        message: 'خطا در ثبت سفارش',
      );
    }
  }

  /// پس از موفقیت پرداخت — آیتم‌های خریداری‌شده را برمی‌گرداند تا از سبد حذف شوند.
  List<CommerceCartItem> purchasedItems() => List.of(_cartItems);

  void reset() {
    createdOrder = null;
    pricing = null;
    errorMessage = '';
    errorCode = '';
    couponError = '';
    _lastGoodPricing = null;
    itemStatus.clear();
    useWallet = false;
    walletRequest = null;
    coupon = '';
    loaded = false;
    notifyListeners();
  }
}

enum CheckoutSubmitOutcome { success, continuePayment, failed, busy }

class CheckoutSubmitResult {
  final CheckoutSubmitOutcome outcome;
  final OrderModel? order;
  final int? paymentId;
  final String paymentUrl;
  final int gatewayAmount;
  final String message;
  final String code;

  const CheckoutSubmitResult({
    required this.outcome,
    this.order,
    this.paymentId,
    this.paymentUrl = '',
    this.gatewayAmount = 0,
    this.message = '',
    this.code = '',
  });
}
