import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../data/documents_api.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'action_codes.dart';

/// Default: shared [httpClientProvider] from tenancy (host overrides Dio).
/// Hosts/tests may still override this provider.
final documentsRepositoryProvider = Provider<DocumentsRepository>((ref) {
  final dio = ref.watch(httpClientProvider);
  return DocumentsApiRepository(dio);
});

final canViewDocumentsProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(DocumentsActions.view) ||
      checker.can(DocumentsActions.upload) ||
      checker.can(DocumentsActions.manage);
});

final canUploadDocumentsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.upload);
});

final canManageDocumentsProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.manage);
});

final canViewTeachingContractProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.contractView);
});

final canManageTeachingContractProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.contractManage);
});

final canConfirmTeachingContractProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.contractConfirm);
});

/// GW3-03 · U-07 — dry-run upload on existing student-bank page.
final canUploadBankImportProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(DocumentsActions.bankImportUpload);
});

final canConfirmBankImportProvider = Provider<bool>((ref) {
  return ref
      .watch(actionCheckerProvider)
      .can(DocumentsActions.bankImportConfirm);
});

/// Lists documents for the active [tenantContextProvider] scope.
final documentsListProvider =
    FutureProvider.autoDispose<List<DocumentData>>((ref) async {
  final tenant = ref.watch(tenantContextProvider);
  final repo = ref.watch(documentsRepositoryProvider);
  return repo.listDocuments(
    centerId: tenant.centerId,
    regionId: tenant.regionId,
  );
});
