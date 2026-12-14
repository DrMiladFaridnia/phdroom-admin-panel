import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final screeningRepositoryProvider = Provider<ScreeningRepository>((ref) {
  throw UnimplementedError("Override screeningRepositoryProvider with Dio client");
});

final canViewScreeningProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ScreeningActions.view) ||
      checker.can(ScreeningActions.manage);
});

final canManageScreeningProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ScreeningActions.manage);
});

final canReceiveCrisisProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ScreeningActions.receiveCrisis);
});
