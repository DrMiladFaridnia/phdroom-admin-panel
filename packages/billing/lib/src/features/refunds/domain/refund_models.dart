class BillingRefund {
  const BillingRefund({
    required this.id,
    required this.amount,
    required this.status,
    this.orderId,
    this.bookingId,
    this.reason = "",
  });

  final int id;
  final String amount;
  final String status;
  final int? orderId;
  final int? bookingId;
  final String reason;
}

class CancelPenalty {
  const CancelPenalty({
    required this.id,
    required this.bookingId,
    required this.amount,
    required this.status,
    this.evaluation = const <String, dynamic>{},
  });

  final int id;
  final int bookingId;
  final String amount;
  final String status;
  final Map<String, dynamic> evaluation;
}

class CancelSettlement {
  const CancelSettlement({
    required this.penalty,
    this.refund,
    this.replayed = false,
  });

  final CancelPenalty penalty;
  final BillingRefund? refund;
  final bool replayed;
}
