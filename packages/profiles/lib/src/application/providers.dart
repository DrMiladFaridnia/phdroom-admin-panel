import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [ProfilesApiRepository].
final profilesRepositoryProvider = Provider<ProfilesRepository>((ref) {
  throw UnimplementedError('Override profilesRepositoryProvider with Dio client');
});

final canViewClientsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ProfilesActions.viewClients) ||
      checker.can(ProfilesActions.manageClients);
});

final canManageClientsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ProfilesActions.manageClients);
});

final canManageInvitationsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ProfilesActions.manageInvitations);
});

final canExportStudentBankProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(ProfilesActions.exportStudentBank);
});

final canViewProvidersProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ProvidersActions.view);
});

final canManageProvidersProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ProvidersActions.manage);
});
