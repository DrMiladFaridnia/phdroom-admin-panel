import "package:billing/src/features/orders/data/billing_repository.dart";
import "package:billing/src/features/refunds/domain/refund_models.dart";
import "package:dio/dio.dart";

class RefundRepository {
  RefundRepository({
    required Dio client,
    required BillingTenantContext tenantContext,
  })  : _client = client,
        _tenantContext = tenantContext;

  final Dio _client;
  final BillingTenantContext _tenantContext;

  // Scope is applied by host CenterContext headers; kept for parity with other repos.
  BillingTenantContext get tenantContext => _tenantContext;

  Future<BillingRefund> refundOrder({
    required int orderId,
    required String amount,
    required String idempotencyKey,
    String reason = "",
    int? bookingId,
  }) async {
    final response = await _client.post(
      "/api/v1/billing/orders/$orderId/refund/",
      data: <String, dynamic>{
        "amount": amount,
        "idempotency_key": idempotencyKey,
        "reason": reason,
        if (bookingId != null) "booking_id": bookingId,
      },
    );
    final data = (response.data as Map<String, dynamic>)["data"] as Map<String, dynamic>;
    final refund = data["refund"] as Map<String, dynamic>;
    return BillingRefund(
      id: refund["id"] as int? ?? 0,
      amount: "${refund["amount"] ?? "0"}",
      status: refund["status"] as String? ?? "",
      orderId: refund["order"] as int?,
      bookingId: refund["booking_id"] as int?,
      reason: refund["reason"] as String? ?? "",
    );
  }

  Future<CancelSettlement> settleCancel({
    required int bookingId,
    int? orderId,
    String basePrice = "0",
    String reason = "",
    String? idempotencyKey,
  }) async {
    final response = await _client.post(
      "/api/v1/billing/bookings/$bookingId/settle-cancel/",
      data: <String, dynamic>{
        if (orderId != null) "order_id": orderId,
        "base_price": basePrice,
        "reason": reason,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          "idempotency_key": idempotencyKey,
      },
    );
    final data = (response.data as Map<String, dynamic>)["data"] as Map<String, dynamic>;
    final penaltyMap = data["penalty"] as Map<String, dynamic>;
    final refundMap = data["refund"] as Map<String, dynamic>?;
    return CancelSettlement(
      penalty: CancelPenalty(
        id: penaltyMap["id"] as int? ?? 0,
        bookingId: penaltyMap["booking_id"] as int? ?? bookingId,
        amount: "${penaltyMap["amount"] ?? "0"}",
        status: penaltyMap["status"] as String? ?? "",
        evaluation: (penaltyMap["evaluation"] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
      ),
      refund: refundMap == null
          ? null
          : BillingRefund(
              id: refundMap["id"] as int? ?? 0,
              amount: "${refundMap["amount"] ?? "0"}",
              status: refundMap["status"] as String? ?? "",
              orderId: refundMap["order"] as int?,
              bookingId: refundMap["booking_id"] as int?,
              reason: refundMap["reason"] as String? ?? "",
            ),
      replayed: data["replayed"] as bool? ?? false,
    );
  }
}
