class BillingOrder {
  const BillingOrder({
    required this.id,
    required this.code,
    required this.status,
    required this.amount,
  });

  final int id;
  final String code;
  final String status;
  final String amount;
}
