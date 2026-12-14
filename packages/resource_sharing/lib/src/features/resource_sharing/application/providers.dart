import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final resourceSharingRepositoryProvider = Provider<ResourceSharingRepository>((ref) {
  throw UnimplementedError(
    'Override resourceSharingRepositoryProvider with Dio client',
  );
});

final canManageResourceSharingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ResourceSharingActions.manage);
});

final canUseResourceSharingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ResourceSharingActions.use);
});
