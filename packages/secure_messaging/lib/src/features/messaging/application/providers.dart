import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final secureMessagingRepositoryProvider =
    Provider<SecureMessagingRepository>((ref) {
  throw UnimplementedError(
    "Override secureMessagingRepositoryProvider with Dio client",
  );
});

final canUseMessagingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(MessagingActions.use);
});
