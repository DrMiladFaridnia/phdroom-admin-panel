import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final intakeRepositoryProvider = Provider<IntakeRepository>((ref) {
  throw UnimplementedError("Override intakeRepositoryProvider with Dio client");
});

final canViewIntakeProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(IntakeActions.view);
});

final canManageIntakeProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(IntakeActions.manage);
});

