import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../data/crm_api.dart';
import '../domain/repositories.dart';
import 'action_codes.dart';

/// Host must override with the shared Dio client.
final httpClientProvider = Provider<Dio>((ref) {
  throw UnimplementedError('Override httpClientProvider with Dio client');
});

final crmRepositoryProvider = Provider<CrmRepository>((ref) {
  return CrmApiRepository(ref.watch(httpClientProvider));
});

final canManageCrmProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(NoticeActions.manageCrm);
});
