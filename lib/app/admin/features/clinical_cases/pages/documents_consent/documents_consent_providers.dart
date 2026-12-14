import 'package:clinical_cases/clinical_cases.dart';
import 'package:consent/consent.dart';
import 'package:documents/documents.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class DocsConsentSnapshot {
  const DocsConsentSnapshot({
    required this.documents,
    required this.consents,
    this.pendingRequiredCount = 0,
    this.fallback,
  });

  final List<ClinicalCaseDocumentData> documents;
  final List<ClientConsentData> consents;
  final int pendingRequiredCount;
  final String? fallback;

  bool get needsSignature => pendingRequiredCount > 0;
}

final caseDocsConsentProvider = FutureProvider.autoDispose
    .family<DocsConsentSnapshot, CaseWorkspaceKey>((ref, key) async {
  List<ClinicalCaseDocumentData> docs = const [];
  List<ClientConsentData> consents = const [];
  var pending = 0;
  String? fallback;
  final canViewDocs = ref.watch(canViewClinicalNotesProvider) ||
      ref.watch(canViewClinicalCasesProvider) ||
      ref.watch(canViewDocumentsProvider);
  if (canViewDocs) {
    try {
      docs = await ref.watch(clinicalNotesRepositoryProvider).listDocuments(
            key.caseId,
            centerId: key.centerId,
            regionId: key.regionId,
            reasonCode: clinicalCaseFixedReason,
          );
    } catch (_) {}
  }
  final customerId = key.customerId;
  if (customerId == null) {
    fallback = 'برای نمایش رضایت‌نامه‌ها، پرونده باید به مشتری متصل باشد.';
  } else if (ref.watch(canViewConsentRecordsProvider)) {
    try {
      final result =
          await ref.watch(consentRepositoryProvider).listClientConsents(
                customerId,
                centerId: key.centerId,
                regionId: key.regionId,
              );
      consents = result.items;
      pending = result.pendingRequiredCount;
    } catch (_) {
      fallback = 'بارگذاری رضایت‌نامه‌ها ناموفق بود';
    }
  }
  return DocsConsentSnapshot(
    documents: docs,
    consents: consents,
    pendingRequiredCount: pending,
    fallback: fallback,
  );
});
