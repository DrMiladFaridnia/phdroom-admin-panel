import 'entities.dart';

abstract class FormBuilderRepository {
  Future<List<FormDefinitionData>> listForms({
    required int centerId,
    required int regionId,
    String? purpose,
    String? code,
  });

  Future<FormDefinitionData> createForm(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<FormDefinitionData> patchForm(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<FormDefinitionData> publishForm(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<FormDefinitionData> archiveForm(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteForm(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<FormResponseData>> listResponses({
    required int centerId,
    required int regionId,
    int? formId,
    String? status,
    String? subjectType,
    String? subjectId,
    String? purpose,
  });

  Future<FormResponseData> createResponse(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<FormResponseData> patchResponse(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<FormShareLink> shareForm(
    int id, {
    required int centerId,
    required int regionId,
    bool regenerate = false,
  });

  Future<PublicFormData> fetchPublicForm(String token);

  Future<void> submitPublicForm(
    String token,
    Map<String, dynamic> answers, {
    String subjectType = 'anonymous',
    String? subjectId,
  });
}
