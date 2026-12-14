import "package:billing/src/features/discounts/data/discount_repository.dart";
import "package:billing/src/features/discounts/domain/discount_models.dart";
import "package:billing/src/features/orders/application/billing_providers.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart"
    hide httpClientProvider, tenantContextProvider;

final discountRepositoryProvider = Provider<DiscountRepository>((ref) {
  return DiscountRepository(
    client: ref.watch(httpClientProvider),
    tenantContext: ref.watch(tenantContextProvider),
  );
});

final discountCodesProvider = FutureProvider<List<DiscountCodeInfo>>((ref) async {
  final _ = ref.watch(actionCheckerProvider);
  return ref.watch(discountRepositoryProvider).listCodes();
});
