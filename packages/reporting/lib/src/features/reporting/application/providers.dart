import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final reportingRepositoryProvider = Provider<ReportingRepository>((ref) {
  throw UnimplementedError(
    'Override reportingRepositoryProvider with Dio client',
  );
});

final canViewReportingProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(ReportingActions.view) ||
      checker.can(ReportingActions.export);
});

final canExportReportingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(ReportingActions.export);
});
