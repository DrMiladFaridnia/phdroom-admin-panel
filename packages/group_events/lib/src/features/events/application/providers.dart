import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final groupEventsRepositoryProvider = Provider<GroupEventsRepository>((ref) {
  throw UnimplementedError(
    "Override groupEventsRepositoryProvider with Dio client",
  );
});

final canManageGroupEventsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(GroupEventsActions.manage);
});

final canRegisterGroupEventsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(GroupEventsActions.register) ||
      checker.can(GroupEventsActions.manage);
});
