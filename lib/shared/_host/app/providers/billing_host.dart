import 'package:billing/billing.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Mutable tenant scope for billing package (synced from CenterProvider).
class HostBillingTenant {
  BillingTenantContext value = const BillingTenantContext(
    centerId: -1,
    regionId: -1,
  );

  void setScope({required int centerId, required int regionId}) {
    value = BillingTenantContext(centerId: centerId, regionId: regionId);
  }
}

final hostBillingTenant = HostBillingTenant();

/// Shared Dio for billing repositories (same ApiClient as other host bridges).
Dio get hostBillingDio => ApiClient().dio;

void syncBillingTenantFromCenter({
  required int centerId,
  required int regionId,
}) {
  hostBillingTenant.setScope(centerId: centerId, regionId: regionId);
}
