import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final referralsRepositoryProvider = Provider<ReferralsRepository>((ref) {
  throw UnimplementedError(
    'Override referralsRepositoryProvider with Dio client',
  );
});

final canManageReferralsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ReferralActions.manage);
});

final canReceiveReferralsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  // Match backend can_receive: manage implies inbox access.
  return checker.can(ReferralActions.receive) ||
      checker.can(ReferralActions.manage);
});
