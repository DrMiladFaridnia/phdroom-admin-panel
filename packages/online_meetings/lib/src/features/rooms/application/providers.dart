import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final onlineMeetingsRepositoryProvider =
    Provider<OnlineMeetingsRepository>((ref) {
  throw UnimplementedError(
    "Override onlineMeetingsRepositoryProvider with Dio client",
  );
});

final canCreateOnlineMeetingsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(OnlineMeetingsActions.create);
});

final canJoinOnlineMeetingsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(OnlineMeetingsActions.join) ||
      checker.can(OnlineMeetingsActions.create);
});
