import "entities.dart";

abstract class SecureMessagingRepository {
  Future<List<SecureThread>> listThreads({
    required int centerId,
    required int regionId,
    int? caseId,
    String? status,
  });

  Future<SecureThread> getThread({
    required int centerId,
    required int regionId,
    required int threadId,
  });

  Future<SecureThread> createThread({
    required int centerId,
    required int regionId,
    required int caseId,
    String subject = "",
    int? clientId,
  });

  Future<List<SecureMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int threadId,
    String? query,
  });

  Future<SecureMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int threadId,
    String body = "",
    int? documentId,
  });

  Future<SecureDocument> uploadDocument({
    required int centerId,
    required int regionId,
    required int threadId,
    required String title,
    required List<int> bytes,
    required String filename,
    String contentType = "application/octet-stream",
  });
}
