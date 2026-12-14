import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class ReceptionApiRepository implements ReceptionRepository {
  ReceptionApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        "center_id": centerId,
        "region_id": regionId,
      };

  Options _opts(String? idempotencyKey) {
    if (idempotencyKey == null || idempotencyKey.isEmpty) {
      return Options();
    }
    return Options(headers: {"Idempotency-Key": idempotencyKey});
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<WalkInBookingResult> createWalkInBooking({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> holdBody,
    String? idempotencyKey,
  }) async {
    final holdRes = await _dio.post(
      "/api/v1/booking/holds/",
      data: holdBody,
      queryParameters: _scope(centerId, regionId),
      options: _opts(idempotencyKey),
    );
    final hold = _data(holdRes);
    final id = (hold["id"] as num?)?.toInt() ?? 0;
    final confirmRes = await _dio.post(
      "/api/v1/booking/holds/$id/confirm/",
      data: const {},
      queryParameters: _scope(centerId, regionId),
      options: _opts(
        idempotencyKey == null ? null : "$idempotencyKey-confirm",
      ),
    );
    return WalkInBookingResult.fromJson(_data(confirmRes));
  }

  @override
  Future<DeskPaymentResult> collectTestPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async {
    final res = await _dio.post(
      "/api/v1/billing/orders/$orderId/pay/test/",
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return DeskPaymentResult.fromJson(_data(res));
  }

  @override
  Future<DeskPaymentResult> collectWalletPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async {
    final res = await _dio.post(
      "/api/v1/billing/orders/$orderId/pay/wallet/",
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return DeskPaymentResult.fromJson(_data(res));
  }

  @override
  Future<DeskPaymentResult> createOrderAndPayTest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> orderBody,
  }) async {
    final createRes = await _dio.post(
      "/api/v1/billing/orders/",
      data: {
        ...orderBody,
        "center_id": centerId,
        "region_id": regionId,
      },
      queryParameters: _scope(centerId, regionId),
    );
    final order = _data(createRes);
    final orderId = (order["id"] as num?)?.toInt() ?? 0;
    final pay = await collectTestPayment(
      centerId: centerId,
      regionId: regionId,
      orderId: orderId,
    );
    return DeskPaymentResult(
      orderId: orderId,
      paymentId: pay.paymentId,
      status: pay.status,
      paymentUrl: pay.paymentUrl,
    );
  }

  @override
  Future<DeskIntakeResult> createIntakeRequest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      "/api/v1/intake/requests/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return DeskIntakeResult.fromJson(_data(res));
  }

  @override
  Future<DeskSessionResult> checkIn({
    required int centerId,
    required int regionId,
    int? bookingId,
    int? sessionId,
    String mode = 'in_person',
  }) async {
    final body = <String, dynamic>{'mode': mode};
    if (bookingId != null) body['booking_id'] = bookingId;
    if (sessionId != null) body['session_id'] = sessionId;
    final res = await _dio.post(
      '/api/v1/desk/check-in/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return DeskSessionResult.fromJson(_data(res));
  }

  @override
  Future<DeskSessionResult> oneClickIntake({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/desk/one-click-intake/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return DeskSessionResult.fromJson(_data(res));
  }

  @override
  Future<DeskQuickSettleResult> quickSettle({
    required int centerId,
    required int regionId,
    required String method,
    required int customerId,
    int? bookingId,
    String? amount,
    String? title,
  }) async {
    final body = <String, dynamic>{
      'method': method,
      'customer_id': customerId,
    };
    if (bookingId != null && bookingId > 0) body['booking_id'] = bookingId;
    if (amount != null && amount.trim().isNotEmpty) body['amount'] = amount.trim();
    if (title != null && title.trim().isNotEmpty) body['title'] = title.trim();
    final res = await _dio.post(
      '/api/v1/desk/quick-settle/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return DeskQuickSettleResult.fromJson(_data(res));
  }
}
