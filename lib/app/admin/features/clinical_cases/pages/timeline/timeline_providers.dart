import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class CaseTimelineQuery {
  const CaseTimelineQuery({
    required this.key,
    this.page = 1,
    this.pageSize = 40,
    this.types = const [],
  });

  final CaseWorkspaceKey key;
  final int page;
  final int pageSize;
  final List<String> types;

  @override
  bool operator ==(Object other) =>
      other is CaseTimelineQuery &&
      other.key == key &&
      other.page == page &&
      other.pageSize == pageSize &&
      _listEq(other.types, types);

  @override
  int get hashCode => Object.hash(key, page, pageSize, Object.hashAll(types));
}

bool _listEq(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final caseTimelineProvider = FutureProvider.autoDispose
    .family<CaseTimelinePage, CaseTimelineQuery>((ref, query) async {
  return ref.watch(clinicalCasesRepositoryProvider).listTimeline(
        query.key.caseId,
        centerId: query.key.centerId,
        regionId: query.key.regionId,
        reasonCode: clinicalCaseFixedReason,
        page: query.page,
        pageSize: query.pageSize,
        types: query.types.isEmpty ? null : query.types,
      );
});
