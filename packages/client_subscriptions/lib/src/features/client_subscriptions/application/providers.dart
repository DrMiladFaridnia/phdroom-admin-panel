import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final clientSubscriptionsRepositoryProvider =
    Provider<ClientSubscriptionsRepository>((ref) {
  throw UnimplementedError(
    'Override clientSubscriptionsRepositoryProvider with Dio client',
  );
});

final canViewClientPlansProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ClientSubscriptionsActions.plansView);
});

final canManageClientPlansProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(ClientSubscriptionsActions.plansManage);
});

final canSellClientSubscriptionsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ClientSubscriptionsActions.sell);
});

final canOperateClientSubscriptionsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ClientSubscriptionsActions.operate);
});

final canRefundClientSubscriptionsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ClientSubscriptionsActions.refund);
});

final canManageClientCorporateProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(ClientSubscriptionsActions.corporateManage);
});
