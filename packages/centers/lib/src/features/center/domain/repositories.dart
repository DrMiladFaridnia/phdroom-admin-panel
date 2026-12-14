import 'entities.dart';

abstract class CentersRepository {
  Future<CenterMyContextData> getMyContext(int centerId);

  Future<CenterProfileData> getMe({
    required int centerId,
    required int regionId,
  });

  Future<CenterProfileData> patchMe(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<List<BranchData>> listBranches({
    required int centerId,
    required int regionId,
  });

  Future<BranchData> createBranch(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<BranchData> patchBranch(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<List<CenterModuleRow>> listModules({
    required int centerId,
    required int regionId,
  });

  Future<List<CenterModuleRow>> putModules(
    List<CenterModuleRow> rows, {
    required int centerId,
    required int regionId,
  });

  Future<List<CenterRoleMappingRow>> listRoleMappings({
    required int centerId,
    required int regionId,
  });

  Future<List<CenterRoleMappingRow>> putRoleMappings(
    List<CenterRoleMappingRow> rows, {
    required int centerId,
    required int regionId,
  });
}
