import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [ServiceCatalogApiRepository].
final serviceCatalogRepositoryProvider = Provider<ServiceCatalogRepository>((ref) {
  throw UnimplementedError(
    'Override serviceCatalogRepositoryProvider with Dio client',
  );
});

final canViewServiceCatalogProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ServiceCatalogActions.view) ||
      checker.can(ServiceCatalogActions.manage);
});

final canManageServiceCatalogProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ServiceCatalogActions.manage);
});
