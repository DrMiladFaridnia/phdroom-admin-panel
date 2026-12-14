class ThreadMember {
  const ThreadMember({
    required this.id,
    required this.role,
    this.userId,
    this.clientId,
  });

  final int id;
  final String role;
  final int? userId;
  final int? clientId;

  factory ThreadMember.fromJson(Map<String, dynamic> json) => ThreadMember(
        id: (json["id"] as num).toInt(),
        role: (json["role"] ?? "").toString(),
        userId: (json["user"] as num?)?.toInt(),
        clientId: (json["client"] as num?)?.toInt(),
      );
}

class SecureThread {
  const SecureThread({
    required this.id,
    required this.caseId,
    required this.status,
    this.subject = "",
    this.members = const [],
    this.messageCount = 0,
  });

  final int id;
  final int caseId;
  final String status;
  final String subject;
  final List<ThreadMember> members;
  final int messageCount;

  factory SecureThread.fromJson(Map<String, dynamic> json) => SecureThread(
        id: (json["id"] as num).toInt(),
        caseId: (json["case_id"] as num).toInt(),
        status: (json["status"] ?? "open").toString(),
        subject: (json["subject"] ?? "").toString(),
        members: (json["members"] as List<dynamic>? ?? const [])
            .map(
              (e) => ThreadMember.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
        messageCount: (json["message_count"] as num?)?.toInt() ?? 0,
      );
}

class SecureMessage {
  const SecureMessage({
    required this.id,
    required this.threadId,
    required this.body,
    required this.sentAt,
    this.senderUserId,
    this.senderClientId,
    this.documentId,
  });

  final int id;
  final int threadId;
  final String body;
  final String sentAt;
  final int? senderUserId;
  final int? senderClientId;
  final int? documentId;

  factory SecureMessage.fromJson(Map<String, dynamic> json) => SecureMessage(
        id: (json["id"] as num).toInt(),
        threadId: (json["thread"] as num).toInt(),
        body: (json["body"] ?? "").toString(),
        sentAt: (json["sent_at"] ?? "").toString(),
        senderUserId: (json["sender_user"] as num?)?.toInt(),
        senderClientId: (json["sender_client"] as num?)?.toInt(),
        documentId: (json["document_id"] as num?)?.toInt(),
      );
}

class SecureDocument {
  const SecureDocument({
    required this.id,
    required this.threadId,
    required this.title,
    this.contentType = "",
    this.sizeBytes = 0,
  });

  final int id;
  final int threadId;
  final String title;
  final String contentType;
  final int sizeBytes;

  factory SecureDocument.fromJson(Map<String, dynamic> json) => SecureDocument(
        id: (json["id"] as num).toInt(),
        threadId: (json["thread"] as num).toInt(),
        title: (json["title"] ?? "").toString(),
        contentType: (json["content_type"] ?? "").toString(),
        sizeBytes: (json["size_bytes"] as num?)?.toInt() ?? 0,
      );
}
