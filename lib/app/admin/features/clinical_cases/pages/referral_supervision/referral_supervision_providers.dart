import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:referrals/referrals.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class ReferralSupervisionSnapshot {
  const ReferralSupervisionSnapshot({
    required this.outgoing,
    required this.incoming,
    required this.assignments,
    required this.sessions,
    required this.notes,
  });

  final List<ReferralData> outgoing;
  final List<ReferralData> incoming;
  final List<SupervisionAssignmentData> assignments;
  final List<SupervisionSessionData> sessions;
  final List<SupervisionFeedbackData> notes;
}

final caseReferralSupervisionProvider = FutureProvider.autoDispose
    .family<ReferralSupervisionSnapshot, CaseWorkspaceKey>((ref, key) async {
  List<ReferralData> outgoing = const [];
  List<ReferralData> incoming = const [];
  List<SupervisionAssignmentData> assignments = const [];
  List<SupervisionSessionData> sessions = const [];
  List<SupervisionFeedbackData> notes = const [];

  final repo = ref.watch(referralsRepositoryProvider);
  try {
    final all = await repo.list(
      centerId: key.centerId,
      regionId: key.regionId,
      caseId: key.caseId,
    );
    outgoing = all
        .where((r) => r.centerId == key.centerId)
        .toList();
  } catch (_) {}

  if (ref.watch(canReceiveReferralsProvider)) {
    try {
      incoming = await repo.list(
        centerId: key.centerId,
        regionId: key.regionId,
        inbox: true,
        caseId: key.caseId,
      );
    } catch (_) {}
  }

  if (ref.watch(canViewSupervisionProvider)) {
    final sup = ref.watch(clinicalSupervisionRepositoryProvider);
    try {
      assignments = await sup.listAssignments(
        centerId: key.centerId,
        regionId: key.regionId,
        mine: false,
        caseId: key.caseId,
      );
    } catch (_) {
      try {
        assignments = await sup.listAssignments(
          centerId: key.centerId,
          regionId: key.regionId,
          caseId: key.caseId,
        );
      } catch (_) {}
    }
    try {
      sessions = await sup.listSessions(
        centerId: key.centerId,
        regionId: key.regionId,
        caseId: key.caseId,
        reasonCode: 'supervision',
      );
    } catch (_) {}
    try {
      notes = await sup.listFeedback(
        centerId: key.centerId,
        regionId: key.regionId,
        caseId: key.caseId,
        reasonCode: 'supervision',
      );
    } catch (_) {}
  }

  return ReferralSupervisionSnapshot(
    outgoing: outgoing,
    incoming: incoming,
    assignments: assignments,
    sessions: sessions,
    notes: notes,
  );
});
