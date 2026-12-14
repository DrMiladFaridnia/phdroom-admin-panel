import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/action_checker.dart';
import '../domain/tenant_context.dart';
import '../features/bootstrap/domain/repositories.dart';

/// Host must override with Dio from ApiClient / bahar_neko core (R-ARC-18 / R-ARC-15).
final httpClientProvider = Provider<Dio>((ref) {
  throw UnimplementedError('Host must override httpClientProvider');
});

/// Host must override from center/region selection (read-only).
final tenantContextProvider = Provider<TenantContext>((ref) {
  return const TenantContext(centerId: -1, regionId: -1);
});

final actionCheckerProvider = Provider<ActionChecker>((ref) {
  return const DenyAllActionChecker();
});

/// Host overrides with Dio-backed [CenterBootstrapApiRepository], or tests
/// with a fake repository.
final centerBootstrapRepositoryProvider =
    Provider<CenterBootstrapRepository>((ref) {
  throw UnimplementedError(
    'Override centerBootstrapRepositoryProvider with Dio client',
  );
});
