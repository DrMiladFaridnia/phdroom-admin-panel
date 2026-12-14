import "entities.dart";

abstract class ClinicalCasesRepository {
  Future<List<ClinicalCaseData>> listCases({
    required int centerId,
    required int regionId,
    int? clientId,
    String? status,
    bool? activeOnly,
    String? q,
  });

  Future<ClinicalCaseData> patchCase(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ClinicalCaseData> openFromIntake(
    int intakeId, {
    required int centerId,
    required int regionId,
  });

  Future<ClinicalCaseData> openFromClient(
    int clientId, {
    required int centerId,
    required int regionId,
  });

  Future<ClinicalCaseData> openFromFormResponse(
    int formResponseId, {
    required int centerId,
    required int regionId,
  });

  Future<CaseTimelinePage> listTimeline(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    int page = 1,
    int pageSize = 40,
    List<String>? types,
  });

  Future<ClinicalCaseData> getCase(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<List<CaseMemberData>> listMembers(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CaseMemberData> addMember(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CaseMemberData> revokeMember(
    int caseId,
    int memberId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ClinicalCaseData> transition(
    int caseId,
    String toStatus, {
    required int centerId,
    required int regionId,
    String reasonCode = "",
    String note = "",
    String? holdUntil,
    String? destinationType,
    int? destinationId,
    String? destinationLabel,
    String? handoverNote,
    String? closingSummary,
    bool? cancelFutureSessions,
    bool? leaveUnpaidOpen,
    Map<String, dynamic>? extras,
  });

  Future<ClinicalCaseData> assignCounselor(
    int caseId, {
    required int userId,
    required String reason,
    String? note,
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CloseImpactData> closeImpact(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<List<StaffLookup>> listStaff({
    required int centerId,
    required int regionId,
  });

  Future<List<CasePartyData>> listParties(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CasePartyData> addParty(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CasePartyData> patchParty(
    int caseId,
    int partyId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CasePartyData> removeParty(
    int caseId,
    int partyId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CaseMyViewData> myView(
    int caseId, {
    required int centerId,
    required int regionId,
  });

  Future<List<CasePartyNoteData>> listPartyNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<CasePartyNoteData> createPartyNote(
    int caseId, {
    required int subjectPartyId,
    required String body,
    bool confidential = true,
    List<int> visibleToPartyIds = const [],
    required int centerId,
    required int regionId,
    String? reasonCode,
  });
}
