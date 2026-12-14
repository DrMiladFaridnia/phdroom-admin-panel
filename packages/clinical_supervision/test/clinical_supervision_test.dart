import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements ClinicalSupervisionRepository {
  @override
  Future<SupervisionAssignmentData> createAssignment({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    return SupervisionAssignmentData(
      id: 11,
      supervisorId: (body['supervisor_id'] as num?)?.toInt() ?? 0,
      caseId: (body['case_id'] as num?)?.toInt(),
      periodStart: body['period_start']?.toString() ?? '',
      periodEnd: body['period_end']?.toString(),
      frequency: body['frequency']?.toString() ?? 'as_needed',
      reasonCode: body['reason_code']?.toString() ?? 'supervision',
      isActive: true,
      centerId: centerId,
      regionId: regionId,
      supervisorName: 'ناظر تست',
    );
  }

  @override
  Future<SupervisionFeedbackData> createFeedback({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    return SupervisionFeedbackData(
      id: 1,
      assignmentId: (body['assignment_id'] as num?)?.toInt() ?? 0,
      comment: body['comment']?.toString() ?? '',
      indicators: body['indicators'] is Map
          ? Map<String, dynamic>.from(body['indicators'] as Map)
          : <String, dynamic>{},
      confidential: body['confidential'] != false,
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<SupervisionSessionData> createSession({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    return SupervisionSessionData(
      id: 4,
      assignmentId: (body['assignment_id'] as num?)?.toInt() ?? 0,
      heldAt: body['held_at']?.toString() ?? '',
      notes: body['notes']?.toString() ?? '',
      confidential: body['confidential'] != false,
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<List<SupervisionAssignmentData>> listAssignments({
    required int centerId,
    required int regionId,
    bool mine = true,
    int? caseId,
  }) async {
    final rows = [
      SupervisionAssignmentData(
        id: 9,
        supervisorId: 3,
        caseId: 42,
        periodStart: '2026-11-01',
        frequency: 'weekly',
        reasonCode: 'supervision',
        isActive: true,
        centerId: centerId,
        regionId: regionId,
      ),
    ];
    if (caseId != null) {
      return rows.where((r) => r.caseId == caseId).toList();
    }
    return rows;
  }

  @override
  Future<List<SupervisionFeedbackData>> listFeedback({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  }) async {
    return [
      SupervisionFeedbackData(
        id: 1,
        assignmentId: assignmentId ?? 9,
        comment: 'یادداشت محرمانه',
        indicators: const {'adherence': 4},
        confidential: true,
        centerId: centerId,
        regionId: regionId,
      ),
    ];
  }

  @override
  Future<List<SupervisionSessionData>> listSessions({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  }) async {
    return [
      SupervisionSessionData(
        id: 2,
        assignmentId: assignmentId ?? 9,
        heldAt: '2026-11-10T09:00:00Z',
        notes: 'جلسه اول',
        confidential: true,
        centerId: centerId,
        regionId: regionId,
      ),
    ];
  }

  @override
  Future<List<int>> supervisedCaseIds({
    required int centerId,
    required int regionId,
    required String reasonCode,
  }) async {
    return const [42];
  }

  @override
  Future<List<SupervisedCaseData>> supervisedCases({
    required int centerId,
    required int regionId,
    required String reasonCode,
  }) async {
    return const [
      SupervisedCaseData(
        id: 42,
        code: 'CC-42',
        clientName: 'مراجع الف',
        status: 'open',
        statusLabel: 'باز',
      ),
    ];
  }
}

void main() {
  test('fake list assignments', () async {
    final repo = _FakeRepo();
    final rows = await repo.listAssignments(centerId: 1, regionId: 1);
    expect(rows.single.caseId, 42);
    expect(rows.single.frequencyLabel, 'هفتگی');
  });

  test('fake supervised cases', () async {
    final repo = _FakeRepo();
    final ids = await repo.supervisedCaseIds(
      centerId: 1,
      regionId: 1,
      reasonCode: 'supervision',
    );
    expect(ids, [42]);
    final cases = await repo.supervisedCases(
      centerId: 1,
      regionId: 1,
      reasonCode: 'supervision',
    );
    expect(cases.single.code, 'CC-42');
  });

  test('fake feedback', () async {
    final repo = _FakeRepo();
    final fb = await repo.createFeedback(
      centerId: 1,
      regionId: 1,
      body: const {
        'assignment_id': 9,
        'comment': 'ok',
        'indicators': {'adherence': 3},
        'confidential': true,
      },
    );
    expect(fb.assignmentId, 9);
    expect(fb.indicators['adherence'], 3);
    expect(fb.confidential, isTrue);
  });

  test('fake assign with frequency and session', () async {
    final repo = _FakeRepo();
    final assigned = await repo.createAssignment(
      centerId: 1,
      regionId: 1,
      body: const {
        'supervisor_provider_id': 5,
        'case_id': 42,
        'period_start': '2026-12-01',
        'period_end': '2027-03-01',
        'frequency': 'biweekly',
        'reason_code': 'supervision',
      },
    );
    expect(assigned.frequency, 'biweekly');
    final session = await repo.createSession(
      centerId: 1,
      regionId: 1,
      body: {
        'assignment_id': assigned.id,
        'held_at': '2026-12-05T10:00:00Z',
        'notes': 'مرور پرونده',
        'confidential': true,
      },
    );
    expect(session.notes, 'مرور پرونده');
    expect(session.confidential, isTrue);
  });
}
