import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final deskRepositoryProvider = Provider<DeskRepository>((ref) {
  throw UnimplementedError("Override deskRepositoryProvider with Dio client");
});

final canViewDeskProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(DeskActions.view) || checker.can(DeskActions.operate);
});

final canOperateDeskProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DeskActions.operate);
});
