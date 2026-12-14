// تست واحد Core Messaging: merge/dedupe و وضعیت Sent/Delivered/Read.
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/app/services/services/support/support_chat_sync.dart';

void main() {
  group('mergeTicketMessages', () {
    test('replaces optimistic local by client_id', () {
      final local = TicketMessageModel(
        id: -1,
        body: 'سلام',
        clientId: 'c-abc',
        senderType: 'customer',
        createdAt: DateTime(2026, 1, 1, 12),
        sendStatus: TicketMessageSendStatus.sending,
      );
      final server = TicketMessageModel(
        id: 42,
        body: 'سلام',
        clientId: 'c-abc',
        senderType: 'customer',
        createdAt: DateTime(2026, 1, 1, 12, 0, 1),
        sendStatus: TicketMessageSendStatus.sent,
      );
      final merged = mergeTicketMessages([local], [server], prepend: false);
      expect(merged, hasLength(1));
      expect(merged.first.id, 42);
      expect(merged.first.clientId, 'c-abc');
    });

    test('dedupes by server id and keeps chronological order', () {
      final a = TicketMessageModel(
        id: 1,
        body: 'اول',
        createdAt: DateTime(2026, 1, 1, 10),
      );
      final b = TicketMessageModel(
        id: 2,
        body: 'دوم',
        createdAt: DateTime(2026, 1, 1, 11),
      );
      final bEdit = TicketMessageModel(
        id: 2,
        body: 'دوم ویرایش',
        createdAt: DateTime(2026, 1, 1, 11),
        isEdited: true,
      );
      final merged = mergeTicketMessages([a, b], [bEdit], prepend: false);
      expect(merged.map((m) => m.id), [1, 2]);
      expect(merged.last.body, 'دوم ویرایش');
      expect(merged.last.isEdited, isTrue);
    });

    test('removes deleted messages by id', () {
      final keep = TicketMessageModel(id: 1, body: 'مانده');
      final gone = TicketMessageModel(id: 2, body: 'حذف');
      final deleted = TicketMessageModel(id: 2, isDeleted: true);
      final merged = mergeTicketMessages([keep, gone], [deleted], prepend: false);
      expect(merged.map((m) => m.id), [1]);
    });
  });

  group('TicketMessageModel.resolveStatus', () {
    final created = DateTime.utc(2026, 3, 1, 10, 0, 0);

    test('keeps sending and failed local statuses', () {
      final sending = TicketMessageModel(
        id: -1,
        createdAt: created,
        sendStatus: TicketMessageSendStatus.sending,
      );
      expect(
        sending.resolveStatus(const TicketLiveState(), mine: true),
        TicketMessageSendStatus.sending,
      );
      final failed = sending.copyWith(sendStatus: TicketMessageSendStatus.failed);
      expect(
        failed.resolveStatus(const TicketLiveState(), mine: true),
        TicketMessageSendStatus.failed,
      );
    });

    test('maps delivered and read watermarks for mine messages', () {
      final msg = TicketMessageModel(
        id: 9,
        createdAt: created,
        sendStatus: TicketMessageSendStatus.sent,
      );
      final delivered = TicketLiveState(
        peerLastDeliveredAt: created.add(const Duration(seconds: 2)),
      );
      expect(
        msg.resolveStatus(delivered, mine: true),
        TicketMessageSendStatus.delivered,
      );
      final read = TicketLiveState(
        peerLastDeliveredAt: created.add(const Duration(seconds: 2)),
        peerLastReadAt: created.add(const Duration(seconds: 5)),
      );
      expect(msg.resolveStatus(read, mine: true), TicketMessageSendStatus.read);
    });

    test('does not mark as read when watermark is before createdAt', () {
      final msg = TicketMessageModel(
        id: 9,
        createdAt: created,
        sendStatus: TicketMessageSendStatus.sent,
      );
      final stale = TicketLiveState(
        peerLastReadAt: created.subtract(const Duration(minutes: 1)),
      );
      expect(msg.resolveStatus(stale, mine: true), TicketMessageSendStatus.sent);
    });
  });

  group('SupportChatSessionCache', () {
    tearDown(SupportChatSessionCache.clear);

    test('stores and peeks snapshots per ticket', () {
      const snap = SupportChatSyncSnapshot(
        messages: [TicketMessageModel(id: 1, body: 'x')],
      );
      SupportChatSessionCache.put(7, snap);
      expect(SupportChatSessionCache.peek(7)?.messages.first.id, 1);
      SupportChatSessionCache.invalidate(7);
      expect(SupportChatSessionCache.peek(7), isNull);
    });
  });
}
