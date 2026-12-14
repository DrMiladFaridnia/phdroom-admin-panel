// lib/app/services/services/commerce/payments_admin_service.dart
// پرداخت‌ها و بازپرداخت‌ها â€” لیست/جزئیات ادمین + ساخت Refund (Wizard از UI).
// سقف بازپرداخت/مقصدها را بک‌اند تعیین می‌کند (Â§26/#39).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class PaymentsAdminService extends CommerceBaseService {
  static const _payments = 'api/v1/payments/admin/';
  static const _refunds = 'api/v1/refunds/admin/';

  Future<Paged<PaymentModel>> listPayments({
    int page = 1,
    String? status,
    String? type,
    String? gateway,
    String? q,
    int? order,
  }) async {
    try {
      final r = await dio.get(_payments, queryParameters: {
        'page': page,
        if (status?.isNotEmpty ?? false) 'status': status,
        'type': ?type,
        if (gateway?.isNotEmpty ?? false) 'gateway': gateway,
        if (q?.isNotEmpty ?? false) 'q': q,
        'order': ?order,
      });
      return Paged.fromJson(r.data, PaymentModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<PaymentModel> paymentDetail(int id) async {
    try {
      final r = await dio.get('$_payments$id/');
      return PaymentModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// حداکثر قابل بازپرداخت = payment.amount âˆ’ جمع refundهای موفق (بک‌اند).
  int refundableAmount(PaymentModel p) =>
      p.amount - p.refunds.fold<int>(0, (s, r) => s + r.amount);

  Future<RefundModel> createRefund({
    required int paymentId,
    required int amount,
    required String destination,
    required String reason,
  }) async {
    try {
      final r = await dio.post('$_payments$paymentId/refund/', data: {
        'amount': amount,
        'destination': destination,
        'reason': reason,
      });
      final data = unwrap(r) as Map<String, dynamic>;
      // پاسخ refund فقط id/status دارد â€” جزئیات از لیست خوانده می‌شود
      return RefundModel(
        id: (data['refund_id'] as num?)?.toInt() ?? 0,
        payment: paymentId,
        order: 0,
        amount: amount,
        destination: destination,
        status: data['status']?.toString() ?? 'PENDING',
        reason: reason,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<RefundModel>> listRefunds({
    int page = 1,
    String? status,
    String? q,
    int? order,
  }) async {
    try {
      final r = await dio.get(_refunds, queryParameters: {
        'page': page,
        if (status?.isNotEmpty ?? false) 'status': status,
        if (q?.isNotEmpty ?? false) 'q': q,
        'order': ?order,
      });
      return Paged.fromJson(r.data, RefundModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// §59–§63 — شبیه‌سازی نتیجه پرداخت فقط برای Payment با درگاه «test»
  /// (سرور در Production این endpoint را می‌بندد). از طریق مسیر واقعی
  /// callback/verify می‌رود؛ فرانت هیچ وضعیتی را جعل نمی‌کند.
  Future<Map<String, dynamic>> simulateTestResult({
    required int paymentId,
    required String result,
    bool amountMismatch = false,
    bool fulfillmentFail = false,
    bool simulateRefundFailure = false,
  }) async {
    try {
      final r = await dio.post('$_payments$paymentId/test-simulate/', data: {
        'result': result,
        if (amountMismatch) 'amount_mismatch': true,
        if (fulfillmentFail) 'fulfillment_fail': true,
        if (simulateRefundFailure) 'simulate_refund_failure': true,
      });
      return unwrap(r) as Map<String, dynamic>;
    } catch (e) {
      fail(e);
    }
  }
}
