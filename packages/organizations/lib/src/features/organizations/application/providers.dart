import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final organizationsRepositoryProvider = Provider<OrganizationsRepository>((ref) {
  throw UnimplementedError(
    'Override organizationsRepositoryProvider with Dio client',
  );
});

final canManageOrganizationsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(OrganizationsActions.manage);
});

final canViewOrgAggregateProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(OrganizationsActions.viewAggregate);
});

final canViewOrgJobsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(OrganizationsActions.jobsView);
});

final canManageOrgJobsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(OrganizationsActions.jobsManage);
});
