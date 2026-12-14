import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final waitlistRepositoryProvider = Provider<WaitlistRepository>((ref) {
  throw UnimplementedError(
    'Override waitlistRepositoryProvider with Dio client',
  );
});

final canManageWaitlistProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(WaitlistActions.manage);
});
