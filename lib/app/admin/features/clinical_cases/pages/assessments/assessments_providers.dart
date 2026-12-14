import 'package:assessments/assessments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

/// Case-scoped assessment assignments = form-builder responses
/// (`purpose=assessment`, `subject_type=clinical_case`).
final caseAssessmentAssignmentsProvider = FutureProvider.autoDispose
    .family<List<FormResponseData>, CaseWorkspaceKey>((ref, key) async {
  if (!ref.watch(canViewFormResponsesProvider) &&
      !ref.watch(canViewAssessmentResultsProvider)) {
    return const [];
  }
  return ref.watch(formBuilderRepositoryProvider).listResponses(
        centerId: key.centerId,
        regionId: key.regionId,
        subjectType: 'clinical_case',
        subjectId: '${key.caseId}',
        purpose: 'assessment',
      );
});

/// Published assessment forms available to assign in this center.
final caseAssessmentFormsProvider = FutureProvider.autoDispose
    .family<List<FormDefinitionData>, CaseWorkspaceKey>((ref, key) async {
  if (!ref.watch(canFillFormsProvider) &&
      !ref.watch(canAdministerAssessmentsProvider)) {
    return const [];
  }
  final rows = await ref.watch(formBuilderRepositoryProvider).listForms(
        centerId: key.centerId,
        regionId: key.regionId,
        purpose: 'assessment',
      );
  return rows
      .where((f) => f.status == 'published' && f.isActive && f.centerId > 0)
      .toList();
});

/// Legacy instrument results still shown in کارنامه when present.
final caseLegacyAssessmentResultsProvider = FutureProvider.autoDispose
    .family<List<AssessmentResultData>, CaseWorkspaceKey>((ref, key) async {
  if (!ref.watch(canViewAssessmentResultsProvider)) return const [];
  return ref.watch(assessmentsRepositoryProvider).listResults(
        clinicalCaseId: key.caseId,
        centerId: key.centerId,
        regionId: key.regionId,
        reasonCode: clinicalCaseFixedReason,
      );
});

Map<String, double> assessmentScoreScales(Map<String, dynamic> score) {
  final out = <String, double>{};
  final scales = score['scales'];
  if (scales is Map) {
    for (final e in scales.entries) {
      if (e.key == 'total') continue;
      final v = e.value;
      if (v is num) out[e.key.toString()] = v.toDouble();
    }
  }
  for (final e in score.entries) {
    if (e.key == 'total' ||
        e.key == 'scales' ||
        e.key == 'item_scores' ||
        e.key == 'interpretation') {
      continue;
    }
    final v = e.value;
    if (v is num) out[e.key.toString()] = v.toDouble();
  }
  return out;
}

Color assessmentProgressColor(FormAssignmentProgress progress) {
  switch (progress) {
    case FormAssignmentProgress.sent:
      return const Color(0xFF2563EB);
    case FormAssignmentProgress.inProgress:
      return const Color(0xFFB45309);
    case FormAssignmentProgress.completed:
      return const Color(0xFF1B7A4E);
  }
}
