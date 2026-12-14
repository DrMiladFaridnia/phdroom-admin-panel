import 'entities.dart';

abstract class ProfilesRepository {
  Future<List<ClientSummary>> listClients({
    required int centerId,
    required int regionId,
  });

  /// GW3-02 · S-04 student bank (server-side q/status/dossier_status).
  Future<List<ClientSummary>> listStudentBank({
    required int centerId,
    required int regionId,
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  });

  /// Bulk CSV/XLSX/JSON bytes from `/students/export/`.
  Future<List<int>> exportStudentBank({
    required int centerId,
    required int regionId,
    String export = 'xlsx',
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  });

  Future<ClientSummary> createClient(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<Map<String, dynamic>> getClient(
    int id, {
    required int centerId,
    required int regionId,
  });

  /// Staff PATCH. Returns the detail payload (`ClientDetailSerializer`).
  Future<Map<String, dynamic>> updateClient(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<List<ProviderSummary>> listProviders({
    required int centerId,
    required int regionId,
  });

  Future<ProviderSummary> createProvider(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ProviderSummary> getProvider(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ProviderSummary> updateProvider(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ProviderSummary> verifyProvider(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<InvitationSummary>> listInvitations({
    required int centerId,
    required int regionId,
  });

  Future<InvitationSummary> createInvitation(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> revokeInvitation(
    int id, {
    required int centerId,
    required int regionId,
  });
}
