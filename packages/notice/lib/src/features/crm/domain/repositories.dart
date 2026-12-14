import 'entities.dart';

abstract class CrmRepository {
  Future<List<CrmTagData>> listTags({
    required int centerId,
    required int regionId,
    String? query,
  });

  Future<CrmTagData> createTag(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<CrmTagData> getTag(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<CrmTagData> patchTag(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteTag(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<CrmContactListData>> listLists({
    required int centerId,
    required int regionId,
    String? query,
  });

  Future<CrmContactListData> createList(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<CrmContactListData> getList(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<CrmContactListData> patchList(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteList(
    int id, {
    required int centerId,
    required int regionId,
  });
}
