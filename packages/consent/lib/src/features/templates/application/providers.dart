import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with a Dio-backed [ConsentApiRepository].
final consentRepositoryProvider = Provider<ConsentRepository>((ref) {
  throw UnimplementedError(
    'Override consentRepositoryProvider with Dio client',
  );
});

final canManageConsentTemplatesProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ConsentActions.manageTemplates);
});

final canViewConsentRecordsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ConsentActions.viewRecords) ||
      checker.can(ConsentActions.manage) ||
      checker.can(ConsentActions.check);
});

final canManageConsentProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ConsentActions.manage);
});
