import "package:billing/src/features/orders/application/billing_providers.dart";
import "package:billing/src/features/refunds/data/refund_repository.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

final refundRepositoryProvider = Provider<RefundRepository>((ref) {
  return RefundRepository(
    client: ref.watch(httpClientProvider),
    tenantContext: ref.watch(tenantContextProvider),
  );
});
