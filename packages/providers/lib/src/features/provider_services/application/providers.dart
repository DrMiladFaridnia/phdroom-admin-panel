import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [ProviderServicesApiRepository].
final providerServicesRepositoryProvider =
    Provider<ProviderServicesRepository>((ref) {
  throw UnimplementedError(
    'Override providerServicesRepositoryProvider with Dio client',
  );
});

final canViewProvidersProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ProvidersActions.view) ||
      checker.can(ProvidersActions.manage);
});

final canManageProvidersProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ProvidersActions.manage);
});

/// Aliases used by service-catalog manage (W1-03).
final canViewProviderServicesProvider = canViewProvidersProvider;
final canManageProviderServicesProvider = canManageProvidersProvider;
