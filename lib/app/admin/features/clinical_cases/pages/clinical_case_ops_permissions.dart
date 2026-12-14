// تب‌های فضای پروندهٔ بالینی — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:assessments/assessments.dart';
import 'package:care_plans/care_plans.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:consent/consent.dart';
import 'package:documents/documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
import 'package:referrals/referrals.dart';
import 'package:service_sessions/service_sessions.dart';

enum ClinicalCaseOpsTabId {
  timeline,
  notes,
  assessments,
  carePlans,
  docsConsent,
  referralSupervision,
}

class ClinicalCaseOpsTabSpec {
  const ClinicalCaseOpsTabSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final ClinicalCaseOpsTabId id;
  final String label;
  final IconData icon;
  final List<String> viewCodes;
  final List<String> manageCodes;
}

const clinicalCaseOpsTabSpecs = <ClinicalCaseOpsTabSpec>[
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.timeline,
    label: 'خط زمانی',
    icon: Icons.timeline_rounded,
    viewCodes: [ClinicalCasesActions.view, ClinicalCasesActions.manage],
    manageCodes: [ClinicalCasesActions.manage],
  ),
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.notes,
    label: 'جلسات و یادداشت',
    icon: Icons.edit_note_rounded,
    viewCodes: [
      ClinicalCasesActions.viewNotes,
      ClinicalCasesActions.writeNotes,
      ClinicalCasesActions.manage,
      ServiceSessionsActions.view,
      ServiceSessionsActions.manage,
    ],
    manageCodes: [
      ClinicalCasesActions.writeNotes,
      ClinicalCasesActions.manage,
    ],
  ),
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.assessments,
    label: 'آزمون‌ها و کارنامه',
    icon: Icons.assessment_outlined,
    viewCodes: [
      AssessmentsActions.viewResults,
      AssessmentsActions.administer,
      AssessmentsActions.manageInstruments,
      FormBuilderActions.viewResponses,
      FormBuilderActions.fill,
      FormBuilderActions.manage,
    ],
    manageCodes: [
      AssessmentsActions.administer,
      AssessmentsActions.manageInstruments,
      FormBuilderActions.fill,
      FormBuilderActions.manage,
    ],
  ),
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.carePlans,
    label: 'برنامه درمان',
    icon: Icons.medical_services_outlined,
    viewCodes: [CarePlanActions.view, CarePlanActions.manage],
    manageCodes: [CarePlanActions.manage],
  ),
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.docsConsent,
    label: 'مدارک و رضایت',
    icon: Icons.folder_copy_outlined,
    viewCodes: [
      DocumentsActions.view,
      DocumentsActions.upload,
      DocumentsActions.manage,
      ConsentActions.viewRecords,
      ConsentActions.manage,
      ConsentActions.check,
    ],
    manageCodes: [
      DocumentsActions.upload,
      DocumentsActions.manage,
      ConsentActions.manage,
      ConsentActions.manageTemplates,
    ],
  ),
  ClinicalCaseOpsTabSpec(
    id: ClinicalCaseOpsTabId.referralSupervision,
    label: 'ارجاع و نظارت',
    icon: Icons.share_outlined,
    viewCodes: [
      ReferralActions.manage,
      ReferralActions.receive,
      SupervisionActions.view,
      SupervisionActions.manage,
    ],
    manageCodes: [ReferralActions.manage, SupervisionActions.manage],
  ),
];

List<ClinicalCaseOpsTabSpec> visibleClinicalCaseOpsTabs(WidgetRef ref) {
  return [
    for (final tab in clinicalCaseOpsTabSpecs)
      if (ref.canAnyAction(tab.viewCodes)) tab,
  ];
}

ClinicalCaseOpsTabId? clinicalCaseOpsTabIdAt(int index) {
  if (index < 0 || index >= clinicalCaseOpsTabSpecs.length) return null;
  return clinicalCaseOpsTabSpecs[index].id;
}

int clinicalCaseOpsIndexOf(ClinicalCaseOpsTabId id) {
  return clinicalCaseOpsTabSpecs.indexWhere((t) => t.id == id);
}
