import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final integrationsRepositoryProvider = Provider<IntegrationsRepository>((ref) {
  throw UnimplementedError(
    'Override integrationsRepositoryProvider with Dio client',
  );
});

final canManageIntegrationsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(IntegrationsActions.manage);
});
