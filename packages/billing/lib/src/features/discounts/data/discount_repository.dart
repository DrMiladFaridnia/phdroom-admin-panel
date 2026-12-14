import "package:billing/src/features/discounts/domain/discount_models.dart";
import "package:billing/src/features/orders/data/billing_repository.dart";
import "package:dio/dio.dart";

class DiscountRepository {
  DiscountRepository({
    required Dio client,
    required BillingTenantContext tenantContext,
  })  : _client = client,
        _tenantContext = tenantContext;

  final Dio _client;
  final BillingTenantContext _tenantContext;

  Map<String, dynamic> get _scopeQuery {
    final ctx = _tenantContext;
    return <String, dynamic>{
      if (ctx.centerId > 0) "center_id": ctx.centerId,
      if (ctx.regionId > 0) "region_id": ctx.regionId,
    };
  }

  Future<DiscountValidation> validate({
    required String code,
    List<Map<String, dynamic>> items = const <Map<String, dynamic>>[],
  }) async {
    final ctx = _tenantContext;
    final response = await _client.post(
      "/api/v1/billing/discounts/validate/",
      data: <String, dynamic>{
        "code": code,
        "items": items,
        if (ctx.centerId > 0) "center_id": ctx.centerId,
        if (ctx.regionId > 0) "region_id": ctx.regionId,
      },
    );
    final data = (response.data as Map<String, dynamic>)["data"] as Map<String, dynamic>;
    return DiscountValidation(
      code: data["code"] as String? ?? code,
      discountAmount: "${data["discount_amount"] ?? "0"}",
      payableAmount: "${data["payable_amount"] ?? "0"}",
    );
  }

  List<int> _scopeIds(dynamic raw) {
    if (raw is! List) return const <int>[];
    final out = <int>[];
    for (final item in raw) {
      if (item is int) {
        out.add(item);
      } else if (item is num) {
        out.add(item.toInt());
      } else {
        final parsed = int.tryParse("$item");
        if (parsed != null) out.add(parsed);
      }
    }
    return out;
  }

  DiscountCodeInfo _mapCode(Map<String, dynamic> map) {
    return DiscountCodeInfo(
      id: map["id"] as int? ?? 0,
      code: map["code"] as String? ?? "",
      kind: map["kind"] as String? ?? "",
      value: "${map["value"] ?? "0"}",
      scopeType: map["scope_type"] as String? ?? "any",
      scopeRef: map["scope_ref"] as String? ?? "",
      scopeIds: _scopeIds(map["scope_ids"]),
      maxUses: map["max_uses"] as int?,
      usedCount: map["used_count"] as int? ?? 0,
      isActive: map["is_active"] as bool? ?? true,
    );
  }

  Future<List<DiscountCodeInfo>> listCodes() async {
    final response = await _client.get(
      "/api/v1/billing/discounts/",
      queryParameters: _scopeQuery,
    );
    final raw = (response.data as Map<String, dynamic>)["data"] as List<dynamic>? ?? <dynamic>[];
    return raw
        .map((item) => _mapCode(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<DiscountCodeInfo> createCode({
    required String code,
    required String kind,
    required String value,
    String scopeType = "any",
    String scopeRef = "",
    List<int>? scopeIds,
    String? maxAmount,
    int? maxUses,
    bool isActive = true,
  }) async {
    final response = await _client.post(
      "/api/v1/billing/discounts/",
      data: <String, dynamic>{
        "code": code,
        "kind": kind,
        "value": value,
        "scope_type": scopeType,
        "scope_ref": scopeRef,
        if (scopeIds != null) "scope_ids": scopeIds,
        if (maxAmount != null) "max_amount": maxAmount,
        if (maxUses != null) "max_uses": maxUses,
        "is_active": isActive,
      },
    );
    final data = (response.data as Map<String, dynamic>)["data"] as Map<String, dynamic>;
    return _mapCode(data);
  }

  Future<DiscountCodeInfo> updateCode({
    required int id,
    Map<String, dynamic> patch = const <String, dynamic>{},
  }) async {
    final response = await _client.patch(
      "/api/v1/billing/discounts/$id/",
      data: patch,
    );
    final data = (response.data as Map<String, dynamic>)["data"] as Map<String, dynamic>;
    return _mapCode(data);
  }

  Future<void> deleteCode(int id) async {
    await _client.delete("/api/v1/billing/discounts/$id/");
  }
}
