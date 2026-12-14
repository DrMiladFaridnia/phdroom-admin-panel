import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final aiGatewayRepositoryProvider = Provider<AiGatewayRepository>((ref) {
  throw UnimplementedError(
    "Override aiGatewayRepositoryProvider with Dio client",
  );
});

final canManageAiGatewayProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AiGatewayActions.manage);
});

final canUseAiGatewayProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(AiGatewayActions.use) ||
      checker.can(AiGatewayActions.manage);
});

final canApproveAiGatewayProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(AiGatewayActions.approve) ||
      checker.can(AiGatewayActions.manage);
});
