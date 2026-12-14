// lib/app/services/services/commerce/customer_wallet_service.dart
// سرویس مشتری کیف‌پول: موجودی، تراکنش‌ها (صفحه‌بندی سرور)، شارژ (Order+Payment).
// Balance هرگز سمت UI تغییر نمی‌کند — فقط از پاسخ سرور (§15/#55).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

class CustomerWalletService extends CommerceBaseService {
  static const _base = 'api/v1/wallet/';
  final CustomerOrderService _orders = CustomerOrderService();

  Future<WalletModel> myWallet() async {
    try {
      final r = await dio.get(_base);
      return WalletModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<WalletTxModel>> transactions({
    int page = 1,
    String? type,
    String? category,
    String? status,
    String? sort,
  }) async {
    try {
      final r = await dio.get('${_base}transactions/', queryParameters: {
        'page': page,
        if (type != null && type.isNotEmpty) 'type': type,
        if (category != null && category.isNotEmpty) 'category': category,
        if (status != null && status.isNotEmpty) 'status': status,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      });
      return Paged.fromJson(r.data, WalletTxModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<WalletTxModel> transactionDetail(int id) async {
    try {
      final r = await dio.get('${_base}transactions/$id/');
      return WalletTxModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// شارژ — سفارش Topup می‌سازد؛ پرداخت/Verify با CommercePaymentFlow.
  /// `transaction` فقط وقتی پر است که نیازی به پرداخت نبوده.
  ///
  /// سرور در این مسیر فقط سفارش را برمی‌گرداند؛ درگاه از همان
  /// `POST /payments/create/` خرید باز می‌شود تا `return_url` (§74) روی
  /// رکورد پرداخت بنشیند و مرورگر پس از تأیید به صفحهٔ نتیجه برگردد.
  Future<OrderPaymentResult> topup({
    required int amount,
    String? coupon,
    String? returnUrl,
  }) async {
    final res = await _createTopupOrder(amount: amount, coupon: coupon);
    if (!res.paymentRequired || res.paymentId != null || res.orderId == null) {
      return res;
    }
    final gateway = await _orders.initiatePayment(
      orderId: res.orderId!,
      gateway: await _orders.defaultGatewayCode(),
      returnUrl: returnUrl,
    );
    return OrderPaymentResult(
      orderId: res.orderId,
      orderNumber: res.orderNumber,
      status: res.status,
      payableAmount: res.payableAmount,
      paymentRequired: true,
      paymentId: gateway.paymentId,
      paymentUrl: gateway.paymentUrl,
      transaction: res.transaction,
    );
  }

  Future<OrderPaymentResult> _createTopupOrder({
    required int amount,
    String? coupon,
  }) async {
    try {
      final r = await dio.post('${_base}topup/', data: {
        'amount': amount,
        if (coupon?.isNotEmpty ?? false) 'coupon': coupon,
      });
      return OrderPaymentResult.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}
