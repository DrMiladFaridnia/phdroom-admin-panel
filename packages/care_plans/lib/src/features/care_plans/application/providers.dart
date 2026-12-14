import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final carePlansRepositoryProvider = Provider<CarePlansRepository>((ref) {
  throw UnimplementedError(
    "Override carePlansRepositoryProvider with Dio client",
  );
});

final canManageCarePlansProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(CarePlanActions.manage);
});

final canViewCarePlansProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(CarePlanActions.view) ||
      checker.can(CarePlanActions.manage);
});
