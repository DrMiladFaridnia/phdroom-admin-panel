import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final auditTrailRepositoryProvider = Provider<AuditTrailRepository>((ref) {
  throw UnimplementedError(
    'Override auditTrailRepositoryProvider with Dio client',
  );
});

final canViewDataAccessProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(AuditTrailActions.viewDataAccess);
});

final canViewSecurityEventsProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(AuditTrailActions.viewSecurityEvents);
});

final canHandleSecurityEventsProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(AuditTrailActions.handleSecurityEvents);
});
