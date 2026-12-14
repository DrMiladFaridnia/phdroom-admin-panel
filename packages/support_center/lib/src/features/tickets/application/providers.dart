import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:tenancy/tenancy.dart";

import "../domain/repositories.dart";
import "action_codes.dart";

final supportCenterRepositoryProvider = Provider<SupportCenterRepository>((ref) {
  throw UnimplementedError(
    "Override supportCenterRepositoryProvider with Dio client",
  );
});

final canManageTenantSupportProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(SupportCenterActions.manageTenant);
});
