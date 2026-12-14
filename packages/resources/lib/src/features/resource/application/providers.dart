import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [ResourcesApiRepository].
final resourcesRepositoryProvider = Provider<ResourcesRepository>((ref) {
  throw UnimplementedError(
    'Override resourcesRepositoryProvider with Dio client',
  );
});

final canViewResourcesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ResourcesActions.view) ||
      checker.can(ResourcesActions.manage);
});

final canManageResourcesProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ResourcesActions.manage);
});
