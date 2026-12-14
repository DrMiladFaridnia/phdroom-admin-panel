import 'package:care_plans/care_plans.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

final caseCarePlansProvider = FutureProvider.autoDispose
    .family<List<CarePlan>, CaseWorkspaceKey>((ref, key) async {
  if (!ref.watch(canViewCarePlansProvider)) return const [];
  return ref.watch(carePlansRepositoryProvider).listPlans(
        centerId: key.centerId,
        regionId: key.regionId,
        caseId: key.caseId,
      );
});
