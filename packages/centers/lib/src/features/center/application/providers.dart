import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [CentersApiRepository].
final centersRepositoryProvider = Provider<CentersRepository>((ref) {
  throw UnimplementedError('Override centersRepositoryProvider with Dio client');
});

final canViewCenterProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(CentersActions.view) ||
      checker.can(CentersActions.manage) ||
      checker.can(CentersActions.manageModules);
});

final canManageCenterProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(CentersActions.manage);
});

final canManageCenterModulesProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(CentersActions.manageModules);
});
