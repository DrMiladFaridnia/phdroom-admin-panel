import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:secure_messaging/secure_messaging.dart";
import "package:tenancy/tenancy.dart";

class _FakeSecureMessagingRepository implements SecureMessagingRepository {
  final List<SecureThread> _threads = [
    const SecureThread(
      id: 1,
      caseId: 10,
      status: "open",
      subject: "گفتگوی آزمون",
      messageCount: 1,
      members: [
        ThreadMember(id: 1, role: "provider", userId: 5),
        ThreadMember(id: 2, role: "client", clientId: 7),
      ],
    ),
  ];

  final List<SecureMessage> _messages = [
    const SecureMessage(
      id: 100,
      threadId: 1,
      body: "سلام",
      sentAt: "2026-01-01T00:00:00Z",
      senderUserId: 5,
    ),
  ];

  @override
  Future<List<SecureThread>> listThreads({
    required int centerId,
    required int regionId,
    int? caseId,
    String? status,
  }) async {
    var rows = _threads;
    if (caseId != null) {
      rows = rows.where((t) => t.caseId == caseId).toList();
    }
    return rows;
  }

  @override
  Future<SecureThread> getThread({
    required int centerId,
    required int regionId,
    required int threadId,
  }) async =>
      _threads.firstWhere((t) => t.id == threadId);

  @override
  Future<SecureThread> createThread({
    required int centerId,
    required int regionId,
    required int caseId,
    String subject = "",
    int? clientId,
  }) async {
    final t = SecureThread(
      id: _threads.length + 1,
      caseId: caseId,
      status: "open",
      subject: subject,
      messageCount: 0,
    );
    _threads.add(t);
    return t;
  }

  @override
  Future<List<SecureMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int threadId,
    String? query,
  }) async {
    var rows = _messages.where((m) => m.threadId == threadId).toList();
    if (query != null && query.isNotEmpty) {
      rows = rows.where((m) => m.body.contains(query)).toList();
    }
    return rows;
  }

  @override
  Future<SecureMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int threadId,
    String body = "",
    int? documentId,
  }) async {
    final m = SecureMessage(
      id: _messages.length + 200,
      threadId: threadId,
      body: body,
      sentAt: "2026-01-02T00:00:00Z",
      documentId: documentId,
    );
    _messages.add(m);
    return m;
  }

  @override
  Future<SecureDocument> uploadDocument({
    required int centerId,
    required int regionId,
    required int threadId,
    required String title,
    required List<int> bytes,
    required String filename,
    String contentType = "application/octet-stream",
  }) async =>
      SecureDocument(
        id: 50,
        threadId: threadId,
        title: title,
        contentType: contentType,
        sizeBytes: bytes.length,
      );
}

void main() {
  test("fake repository lists threads and sends messages", () async {
    final repo = _FakeSecureMessagingRepository();
    final threads = await repo.listThreads(centerId: 1, regionId: 1);
    expect(threads, hasLength(1));
    expect(threads.first.subject, "گفتگوی آزمون");

    final sent = await repo.sendMessage(
      centerId: 1,
      regionId: 1,
      threadId: 1,
      body: "پیام جدید",
    );
    expect(sent.body, "پیام جدید");

    final msgs = await repo.listMessages(
      centerId: 1,
      regionId: 1,
      threadId: 1,
    );
    expect(msgs.length, greaterThanOrEqualTo(2));
  });

  test("canUseMessagingProvider reads action checker override", () {
    final container = ProviderContainer(
      overrides: [
        secureMessagingRepositoryProvider.overrideWithValue(
          _FakeSecureMessagingRepository(),
        ),
        actionCheckerProvider.overrideWithValue(
          const _AllowMessagingChecker(),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(canUseMessagingProvider), isTrue);
  });

  test("entity fromJson maps API payload", () {
    final thread = SecureThread.fromJson({
      "id": 9,
      "case_id": 3,
      "status": "open",
      "subject": "س",
      "message_count": 2,
      "members": [
        {"id": 1, "role": "provider", "user": 4, "client": null},
      ],
    });
    expect(thread.id, 9);
    expect(thread.members.single.userId, 4);

    final msg = SecureMessage.fromJson({
      "id": 1,
      "thread": 9,
      "body": "متن",
      "sent_at": "t",
      "sender_user": 4,
      "sender_client": null,
      "document_id": null,
    });
    expect(msg.body, "متن");
  });
}

class _AllowMessagingChecker implements ActionChecker {
  const _AllowMessagingChecker();

  @override
  bool can(String actionCode) => actionCode == MessagingActions.use;
}
