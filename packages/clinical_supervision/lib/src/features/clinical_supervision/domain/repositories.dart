import 'entities.dart';

abstract class ClinicalSupervisionRepository {
  Future<List<SupervisionAssignmentData>> listAssignments({
    required int centerId,
    required int regionId,
    bool mine = true,
    int? caseId,
  });

  Future<SupervisionAssignmentData> createAssignment({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<int>> supervisedCaseIds({
    required int centerId,
    required int regionId,
    required String reasonCode,
  });

  Future<List<SupervisedCaseData>> supervisedCases({
    required int centerId,
    required int regionId,
    required String reasonCode,
  });

  Future<List<SupervisionFeedbackData>> listFeedback({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  });

  Future<SupervisionFeedbackData> createFeedback({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<SupervisionSessionData>> listSessions({
    required int centerId,
    required int regionId,
    int? assignmentId,
    int? caseId,
    String? reasonCode,
  });

  Future<SupervisionSessionData> createSession({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });
}
