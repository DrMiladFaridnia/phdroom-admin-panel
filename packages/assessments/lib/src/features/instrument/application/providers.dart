import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final assessmentsRepositoryProvider = Provider<AssessmentsRepository>((ref) {
  throw UnimplementedError(
    "Override assessmentsRepositoryProvider with Dio client",
  );
});

final canManageInstrumentsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AssessmentsActions.manageInstruments);
});

final canViewAssessmentResultsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(AssessmentsActions.viewResults) ||
      checker.can(AssessmentsActions.administer) ||
      checker.can(AssessmentsActions.manageInstruments);
});

final canAdministerAssessmentsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(AssessmentsActions.administer) ||
      checker.can(AssessmentsActions.manageInstruments);
});
