import "package:billing/src/features/orders/data/billing_repository.dart";
import "package:billing/src/features/orders/domain/billing_models.dart";
import "package:dio/dio.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

final httpClientProvider = Provider<Dio>((ref) {
  throw UnimplementedError("Host must override httpClientProvider");
});

final tenantContextProvider = Provider<BillingTenantContext>((ref) {
  return const BillingTenantContext(centerId: -1, regionId: -1);
});

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(
    client: ref.watch(httpClientProvider),
    tenantContext: ref.watch(tenantContextProvider),
  );
});

final billingOrdersProvider = FutureProvider<List<BillingOrder>>((ref) async {
  final _ = ref.watch(actionCheckerProvider);
  return ref.watch(billingRepositoryProvider).listOrders();
});
