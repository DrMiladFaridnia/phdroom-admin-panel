// test/support_message_status_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';

void main() {
  group('TicketMessageModel.resolveStatus', () {
    final created = DateTime.parse('2026-01-01T12:00:00Z');

    TicketMessageModel msg({TicketMessageSendStatus? status}) =>
        TicketMessageModel(
          id: 10,
          body: 'سلام',
          senderType: 'customer',
          createdAt: created,
          sendStatus: status ?? TicketMessageSendStatus.sent,
        );

    test('keeps sending/failed local statuses', () {
      final live = TicketLiveState(peerLastReadAt: created.add(const Duration(hours: 1)));
      expect(
        msg(status: TicketMessageSendStatus.sending).resolveStatus(live, mine: true),
        TicketMessageSendStatus.sending,
      );
      expect(
        msg(status: TicketMessageSendStatus.failed).resolveStatus(live, mine: true),
        TicketMessageSendStatus.failed,
      );
    });

    test('maps delivered and read from peer watermarks', () {
      final delivered = TicketLiveState(
        peerLastDeliveredAt: created.add(const Duration(minutes: 1)),
      );
      expect(
        msg().resolveStatus(delivered, mine: true),
        TicketMessageSendStatus.delivered,
      );

      final read = TicketLiveState(
        peerLastDeliveredAt: created.add(const Duration(minutes: 1)),
        peerLastReadAt: created.add(const Duration(minutes: 2)),
      );
      expect(msg().resolveStatus(read, mine: true), TicketMessageSendStatus.read);
    });

    test('sent when peer has not caught up', () {
      final live = TicketLiveState(
        peerLastDeliveredAt: created.subtract(const Duration(minutes: 1)),
      );
      expect(msg().resolveStatus(live, mine: true), TicketMessageSendStatus.sent);
    });
  });

  group('TicketLiveState.fromJson', () {
    test('parses typing and presence flags', () {
      final s = TicketLiveState.fromJson({
        'peer_online': true,
        'peer_typing': true,
        'peer_recording': false,
        'peer_last_read_at': '2026-01-01T12:00:00Z',
      });
      expect(s.peerOnline, isTrue);
      expect(s.peerTyping, isTrue);
      expect(s.peerRecording, isFalse);
      expect(s.peerLastReadAt, isNotNull);
    });
  });
}
