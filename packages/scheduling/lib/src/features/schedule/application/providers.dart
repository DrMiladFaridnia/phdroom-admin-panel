import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final schedulingRepositoryProvider = Provider<SchedulingRepository>((ref) {
  throw UnimplementedError(
    'Override schedulingRepositoryProvider with Dio client',
  );
});

/// Reads live [actionCheckerProvider] (host overrides DenyAll after
/// PermissionCache loads). Do not hard-code `false`.
final canViewSchedulingProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SchedulingActions.view) ||
      checker.can(SchedulingActions.manage);
});

/// True when the user may create/edit shifts & leaves.
///
/// Host must override [actionCheckerProvider] (see `hostActionCheckerOverride`)
/// so this flips to `true` after permissions load — including «مدیریت کل» /
/// superuser scopes that receive `scheduling.manage`.
///
/// Scope of *whose* schedule may be edited is enforced in the UI:
/// counselors with this permission edit only their own row; admins manage all.
final canManageSchedulingProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SchedulingActions.manage);
});

/// True when the user may run auto-planning drafts (and edit/discard them).
final canRunPlanningProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SchedulingActions.planRun);
});

/// True when the user may publish a draft planning run to bookings.
final canPublishPlanningProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SchedulingActions.planPublish);
});

/// True when the user may compute / apply what-if planning suggestions.
final canSuggestPlanningProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SchedulingActions.planSuggest);
});
