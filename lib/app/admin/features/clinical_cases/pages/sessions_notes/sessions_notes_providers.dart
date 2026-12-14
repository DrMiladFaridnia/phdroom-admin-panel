import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class SessionsNotesSnapshot {
  const SessionsNotesSnapshot({
    required this.sessions,
    required this.notes,
    this.sessionsFailed = false,
    this.notesFailed = false,
  });

  final List<ServiceSessionData> sessions;
  final List<ClinicalNoteData> notes;
  final bool sessionsFailed;
  final bool notesFailed;

  List<ServiceSessionData> get upcoming {
    final rows = sessions.where(isUpcomingSession).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return rows;
  }

  List<ServiceSessionData> get past {
    final rows = sessions.where((s) => !isUpcomingSession(s)).toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
    return rows;
  }
}

bool isUpcomingSession(ServiceSessionData session) {
  if (session.isCancelled) return false;
  final end = DateTime.tryParse(session.endAt);
  final start = DateTime.tryParse(session.startAt);
  final mark = end ?? start;
  if (mark == null) return session.isScheduled || session.isInProgress;
  return mark.toLocal().isAfter(DateTime.now());
}

final sessionsNotesProvider = FutureProvider.autoDispose
    .family<SessionsNotesSnapshot, CaseWorkspaceKey>((ref, key) async {
  var sessions = const <ServiceSessionData>[];
  var notes = const <ClinicalNoteData>[];
  var sessionsFailed = false;
  var notesFailed = false;

  if (ref.watch(canViewServiceSessionsProvider)) {
    try {
      sessions = await ref.watch(serviceSessionsRepositoryProvider).listSessions(
            centerId: key.centerId,
            regionId: key.regionId,
            caseId: key.caseId,
          );
    } catch (_) {
      sessionsFailed = true;
    }
  }

  if (ref.watch(canViewClinicalNotesProvider)) {
    try {
      notes = await ref.watch(clinicalNotesRepositoryProvider).listNotes(
            key.caseId,
            centerId: key.centerId,
            regionId: key.regionId,
            reasonCode: clinicalCaseFixedReason,
          );
      notes = [...notes]..sort((a, b) {
          if (a.isDraft != b.isDraft) return a.isDraft ? -1 : 1;
          return (b.createdAt ?? '').compareTo(a.createdAt ?? '');
        });
    } catch (_) {
      notesFailed = true;
    }
  }

  return SessionsNotesSnapshot(
    sessions: sessions,
    notes: notes,
    sessionsFailed: sessionsFailed,
    notesFailed: notesFailed,
  );
});
