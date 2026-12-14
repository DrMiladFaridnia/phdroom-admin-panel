import "package:billing/src/features/orders/domain/billing_models.dart";
import "package:dio/dio.dart";

class BillingRepository {
  BillingRepository({
    required Dio client,
    required BillingTenantContext tenantContext,
  })  : _client = client,
        _tenantContext = tenantContext;

  final Dio _client;
  final BillingTenantContext _tenantContext;

  Future<List<BillingOrder>> listOrders() async {
    final ctx = _tenantContext;
    final response = await _client.get(
      "/api/v1/billing/orders/",
      queryParameters: {
        if (ctx.centerId > 0) "center_id": ctx.centerId,
        if (ctx.regionId > 0) "region_id": ctx.regionId,
      },
    );
    final raw = (response.data as Map<String, dynamic>)["data"] as List<dynamic>? ?? <dynamic>[];
    return raw
        .map(
          (item) => BillingOrder(
            id: item["id"] as int? ?? 0,
            code: item["code"] as String? ?? "",
            status: item["status"] as String? ?? "",
            amount: "${item["amount"] ?? "0"}",
          ),
        )
        .toList(growable: false);
  }
}

class BillingTenantContext {
  const BillingTenantContext({
    required this.centerId,
    required this.regionId,
  });

  final int centerId;
  final int regionId;
}
