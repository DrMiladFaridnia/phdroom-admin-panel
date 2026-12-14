import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final clinicalSupervisionRepositoryProvider =
    Provider<ClinicalSupervisionRepository>((ref) {
  throw UnimplementedError(
    'Override clinicalSupervisionRepositoryProvider with Dio client',
  );
});

final canViewSupervisionProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(SupervisionActions.view) ||
      checker.can(SupervisionActions.manage);
});

final canManageSupervisionProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(SupervisionActions.manage);
});
