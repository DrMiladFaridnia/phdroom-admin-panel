import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final serviceSessionsRepositoryProvider =
    Provider<ServiceSessionsRepository>((ref) {
  throw UnimplementedError(
    "Override serviceSessionsRepositoryProvider with Dio client",
  );
});

final canManageServiceSessionsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ServiceSessionsActions.manage);
});

final canDocumentServiceSessionsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ServiceSessionsActions.document) ||
      checker.can(ServiceSessionsActions.manage);
});

final canViewServiceSessionsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ServiceSessionsActions.view) ||
      checker.can(ServiceSessionsActions.manage) ||
      checker.can(ServiceSessionsActions.document);
});
