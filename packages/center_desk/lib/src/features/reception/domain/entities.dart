class WalkInBookingResult {
  const WalkInBookingResult({
    required this.bookingId,
    required this.code,
    required this.status,
  });

  final int bookingId;
  final String code;
  final String status;

  factory WalkInBookingResult.fromJson(Map<String, dynamic> json) {
    return WalkInBookingResult(
      bookingId: (json["id"] as num?)?.toInt() ?? 0,
      code: (json["code"] as String?) ?? "",
      status: (json["status"] as String?) ?? "",
    );
  }
}

class DeskPaymentResult {
  const DeskPaymentResult({
    required this.orderId,
    required this.paymentId,
    required this.status,
    this.paymentUrl = "",
  });

  final int orderId;
  final int paymentId;
  final String status;
  final String paymentUrl;

  factory DeskPaymentResult.fromJson(Map<String, dynamic> json) {
    final order = json["order"];
    final payment = json["payment"];
    final orderMap = order is Map ? Map<String, dynamic>.from(order) : <String, dynamic>{};
    final paymentMap =
        payment is Map ? Map<String, dynamic>.from(payment) : <String, dynamic>{};
    return DeskPaymentResult(
      orderId: (orderMap["id"] as num?)?.toInt() ??
          (json["order_id"] as num?)?.toInt() ??
          0,
      paymentId: (paymentMap["id"] as num?)?.toInt() ?? 0,
      status: (paymentMap["status"] as String?) ??
          (orderMap["status"] as String?) ??
          "",
      paymentUrl: (json["payment_url"] as String?) ??
          ((paymentMap["request_payload"] is Map)
              ? ((paymentMap["request_payload"] as Map)["payment_url"]
                      as String? ??
                  "")
              : ""),
    );
  }
}

class DeskIntakeResult {
  const DeskIntakeResult({
    required this.id,
    required this.status,
  });

  final int id;
  final String status;

  factory DeskIntakeResult.fromJson(Map<String, dynamic> json) {
    return DeskIntakeResult(
      id: (json["id"] as num?)?.toInt() ?? 0,
      status: (json["status"] as String?) ?? "",
    );
  }
}

class DeskSessionResult {
  const DeskSessionResult({
    required this.id,
    required this.bookingId,
    required this.caseId,
    required this.status,
    this.clientName = '',
  });

  final int id;
  final int bookingId;
  final int caseId;
  final String status;
  final String clientName;

  factory DeskSessionResult.fromJson(Map<String, dynamic> json) {
    return DeskSessionResult(
      id: (json["id"] as num?)?.toInt() ?? 0,
      bookingId: (json["booking_id"] as num?)?.toInt() ?? 0,
      caseId: (json["case_id"] as num?)?.toInt() ?? 0,
      status: (json["status"] as String?) ?? "",
      clientName: (json["client_name"] as String?) ?? "",
    );
  }
}

class DeskQuickSettleResult {
  const DeskQuickSettleResult({
    required this.method,
    required this.status,
    this.bookingId,
    this.orderId,
    this.paymentId,
    this.amount = '',
    this.trackingCode = '',
    this.packageLabel = '',
    this.remainingUnits,
    this.receiptMethodLabel = '',
  });

  final String method;
  final String status;
  final int? bookingId;
  final int? orderId;
  final int? paymentId;
  final String amount;
  final String trackingCode;
  final String packageLabel;
  final int? remainingUnits;
  final String receiptMethodLabel;

  factory DeskQuickSettleResult.fromJson(Map<String, dynamic> json) {
    return DeskQuickSettleResult(
      method: (json['method'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      bookingId: (json['booking_id'] as num?)?.toInt(),
      orderId: (json['order_id'] as num?)?.toInt(),
      paymentId: (json['payment_id'] as num?)?.toInt(),
      amount: json['amount']?.toString() ?? '',
      trackingCode: (json['tracking_code'] as String?) ?? '',
      packageLabel: (json['package_label'] as String?) ?? '',
      remainingUnits: (json['remaining_units'] as num?)?.toInt(),
      receiptMethodLabel: (json['receipt_method_label'] as String?) ?? '',
    );
  }
}
