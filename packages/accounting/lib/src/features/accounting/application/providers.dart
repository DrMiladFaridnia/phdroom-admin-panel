import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final accountingRepositoryProvider = Provider<AccountingRepository>((ref) {
  throw UnimplementedError(
    'Override accountingRepositoryProvider with Dio client',
  );
});

final canViewAccountingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.view);
});

final canManageAccountingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.manage);
});

final canSettleAccountingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.settle);
});

final canViewTeachingFeeProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.feeView);
});

final canManageTeachingFeeProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.feeManage);
});

final canSettleTeachingFeeProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AccountingActions.feeSettle);
});
