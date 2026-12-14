import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [FormBuilderApiRepository].
final formBuilderRepositoryProvider = Provider<FormBuilderRepository>((ref) {
  throw UnimplementedError(
    'Override formBuilderRepositoryProvider with Dio client',
  );
});

final canManageFormsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(FormBuilderActions.manage);
});

/// Manage implies view, matching `form_builder.permissions.can_view_responses`.
final canViewFormResponsesProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(FormBuilderActions.viewResponses) ||
      checker.can(FormBuilderActions.manage);
});

/// Manage implies fill, matching `form_builder.permissions.can_fill`.
final canFillFormsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(FormBuilderActions.fill) ||
      checker.can(FormBuilderActions.manage);
});
