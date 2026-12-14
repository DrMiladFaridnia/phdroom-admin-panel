import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:support_center/support_center.dart";
import "package:tenancy/tenancy.dart";

class _FakeSupportCenterRepository implements SupportCenterRepository {
  final List<TenantTicket> _tickets = [
    const TenantTicket(
      id: 1,
      centerId: 10,
      regionId: 2,
      subject: "مشکل نوبت",
      description: "نمی‌توانم نوبت بگیرم",
      queue: "general",
      status: "open",
      category: "booking",
    ),
  ];

  final List<TenantTicketMessage> _messages = [
    const TenantTicketMessage(
      id: 100,
      ticketId: 1,
      body: "سلام، در حال بررسی هستیم",
      senderUserId: 5,
    ),
  ];

  @override
  Future<List<TenantTicket>> listTickets({
    required int centerId,
    required int regionId,
    String? queue,
    String? status,
  }) async {
    return _tickets.where((t) {
      if (queue != null && queue.isNotEmpty && t.queue != queue) return false;
      if (status != null && status.isNotEmpty && t.status != status) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<TenantTicket> getTicket({
    required int centerId,
    required int regionId,
    required int ticketId,
  }) async =>
      _tickets.firstWhere((t) => t.id == ticketId);

  @override
  Future<TenantTicket> createTicket({
    required int centerId,
    required int regionId,
    required String subject,
    String description = "",
    String queue = "general",
    String category = "",
    int? customerId,
    int? assigneeId,
  }) async {
    final t = TenantTicket(
      id: _tickets.length + 1,
      centerId: centerId,
      regionId: regionId,
      subject: subject,
      description: description,
      queue: queue,
      status: "open",
      category: category,
      customerId: customerId,
      assigneeId: assigneeId,
    );
    _tickets.add(t);
    return t;
  }

  @override
  Future<TenantTicket> updateTicket({
    required int centerId,
    required int regionId,
    required int ticketId,
    String? subject,
    String? description,
    String? queue,
    String? category,
    String? status,
    int? assigneeId,
  }) async {
    final idx = _tickets.indexWhere((t) => t.id == ticketId);
    final old = _tickets[idx];
    final updated = TenantTicket(
      id: old.id,
      centerId: old.centerId,
      regionId: old.regionId,
      subject: subject ?? old.subject,
      description: description ?? old.description,
      queue: queue ?? old.queue,
      status: status ?? old.status,
      category: category ?? old.category,
      customerId: old.customerId,
      assigneeId: assigneeId ?? old.assigneeId,
      createdById: old.createdById,
      createdAt: old.createdAt,
      updatedAt: old.updatedAt,
      closedAt: old.closedAt,
    );
    _tickets[idx] = updated;
    return updated;
  }

  @override
  Future<List<TenantTicketMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int ticketId,
  }) async =>
      _messages.where((m) => m.ticketId == ticketId).toList();

  @override
  Future<TenantTicketMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int ticketId,
    required String body,
    bool isInternal = false,
  }) async {
    final m = TenantTicketMessage(
      id: _messages.length + 200,
      ticketId: ticketId,
      body: body,
      isInternal: isInternal,
      senderUserId: 5,
    );
    _messages.add(m);
    return m;
  }
}

class _AllowAllChecker implements ActionChecker {
  @override
  bool can(String code) => true;
}

void main() {
  test("fake repository lists and creates tickets", () async {
    final repo = _FakeSupportCenterRepository();
    final listed = await repo.listTickets(centerId: 10, regionId: 2);
    expect(listed, hasLength(1));
    expect(listed.first.subject, "مشکل نوبت");

    final created = await repo.createTicket(
      centerId: 10,
      regionId: 2,
      subject: "سوال مالی",
      queue: "billing",
    );
    expect(created.id, 2);
    expect(created.queue, "billing");

    final msgs = await repo.listMessages(
      centerId: 10,
      regionId: 2,
      ticketId: 1,
    );
    expect(msgs, hasLength(1));
  });

  test("canManageTenantSupportProvider respects action checker", () {
    final allow = ProviderContainer(
      overrides: [
        actionCheckerProvider.overrideWithValue(_AllowAllChecker()),
        supportCenterRepositoryProvider.overrideWithValue(
          _FakeSupportCenterRepository(),
        ),
      ],
    );
    addTearDown(allow.dispose);
    expect(allow.read(canManageTenantSupportProvider), isTrue);

    final deny = ProviderContainer(
      overrides: [
        actionCheckerProvider.overrideWithValue(const DenyAllActionChecker()),
      ],
    );
    addTearDown(deny.dispose);
    expect(deny.read(canManageTenantSupportProvider), isFalse);
  });

  test("queue and status labels are localized", () {
    expect(SupportCenterStrings.queueLabelOf("billing"), "مالی");
    expect(SupportCenterStrings.statusLabelOf("closed"), "بسته");
  });
}
