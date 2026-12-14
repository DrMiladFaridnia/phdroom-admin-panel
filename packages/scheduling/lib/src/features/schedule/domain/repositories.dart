import 'entities.dart';

abstract class SchedulingRepository {
  Future<List<ShiftData>> listShifts({
    required int centerId,
    required int regionId,
  });

  Future<ShiftData> createShift(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  /// Apply weekly pattern across a date range (bulk create).
  Future<List<ShiftData>> bulkCreateWeeklyShifts(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ShiftData> patchShift(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteShift(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<AvailabilityExceptionData>> listExceptions({
    required int centerId,
    required int regionId,
  });

  Future<AvailabilityExceptionData> createException(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<AvailabilityExceptionData> patchException(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteException(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<FreeSlotData>> listFreeSlots({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> query,
  });

  Future<CalendarFeedData> listCalendarFeed({
    required int centerId,
    required int regionId,
    required String dateFrom,
    required String dateTo,
    int? branchId,
    bool includeOnline = true,
  });

  /// Lightweight poll token; refetch feed only when this string changes.
  Future<String> getCalendarFeedVersion({
    required int centerId,
    required int regionId,
    required String dateFrom,
    required String dateTo,
    int? branchId,
  });

  Future<SchedulingSettingsData> getSchedulingSettings({
    required int centerId,
    required int regionId,
  });

  Future<SchedulingSettingsData> patchSchedulingSettings(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRequestData> createPlanningRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRunData> createPlanningRun(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRunData> getPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRunItemData> patchPlanningRunItem(
    int runId,
    int itemId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRunData> publishPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningRunData> discardPlanningRun(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<PlanningSuggestionsResult> listPlanningSuggestions({
    required int centerId,
    required int regionId,
    int? runId,
    int? branchId,
    String? dateFrom,
    String? dateTo,
    bool refresh = false,
    int? topN,
  });

  Future<PlanningSuggestionApplyResult> applyPlanningSuggestion(
    int id, {
    required int centerId,
    required int regionId,
  });
}
