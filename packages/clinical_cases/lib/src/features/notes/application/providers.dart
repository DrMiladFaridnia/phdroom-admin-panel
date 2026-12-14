import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../../case/application/action_codes.dart";
import "../domain/repositories.dart";

final clinicalNotesRepositoryProvider = Provider<ClinicalNotesRepository>((ref) {
  throw UnimplementedError(
    "Override clinicalNotesRepositoryProvider with Dio client",
  );
});

final canViewClinicalNotesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.viewNotes) ||
      checker.can(ClinicalCasesActions.writeNotes) ||
      checker.can(ClinicalCasesActions.manage);
});

final canWriteClinicalNotesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ClinicalCasesActions.writeNotes) ||
      checker.can(ClinicalCasesActions.manage);
});

final canViewConfidentialNotesProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(ClinicalCasesActions.notesConfidential);
});
