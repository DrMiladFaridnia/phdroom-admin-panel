import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final clinicalCasesRepositoryProvider = Provider<ClinicalCasesRepository>((ref) {
  throw UnimplementedError(
    "Override clinicalCasesRepositoryProvider with Dio client",
  );
});

final canViewClinicalCasesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.view) ||
      checker.can(ClinicalCasesActions.manage);
});

final canManageClinicalCasesProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ClinicalCasesActions.manage);
});

final canCloseClinicalCasesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.close) ||
      checker.can(ClinicalCasesActions.manage);
});

final canAssignCounselorProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.assignCounselor) ||
      checker.can(ClinicalCasesActions.manage);
});

final canTransferClinicalCasesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.transfer) ||
      checker.can(ClinicalCasesActions.manage);
});
