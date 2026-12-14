class DiscountCodeInfo {
  const DiscountCodeInfo({
    required this.id,
    required this.code,
    required this.kind,
    required this.value,
    required this.scopeType,
    this.scopeRef = "",
    this.scopeIds = const <int>[],
    this.maxUses,
    this.usedCount = 0,
    this.isActive = true,
  });

  final int id;
  final String code;
  final String kind;
  final String value;
  final String scopeType;
  final String scopeRef;
  final List<int> scopeIds;
  final int? maxUses;
  final int usedCount;
  final bool isActive;
}

class DiscountValidation {
  const DiscountValidation({
    required this.code,
    required this.discountAmount,
    required this.payableAmount,
  });

  final String code;
  final String discountAmount;
  final String payableAmount;
}
