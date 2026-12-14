import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final centerPlansRepositoryProvider = Provider<CenterPlansRepository>((ref) {
  throw UnimplementedError(
    'Override centerPlansRepositoryProvider with Dio client',
  );
});

final canManageCenterPlansProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(CenterPlansActions.manage);
});
