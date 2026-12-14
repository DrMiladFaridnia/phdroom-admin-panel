// مرحله ۷ — تست فشار merge، سقف حافظه، LRU کش جلسه، dispose بدون نشت listener.
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/app/services/services/support/support_chat_sync.dart';

TicketMessageModel _msg(int id, {String clientId = '', String body = ''}) {
  return TicketMessageModel(
    id: id,
    body: body.isEmpty ? 'm$id' : body,
    clientId: clientId,
    createdAt: DateTime.utc(2026, 1, 1).add(Duration(seconds: id)),
  );
}

void main() {
  setUp(SupportChatSessionCache.clear);

  group('mergeTicketMessages pressure', () {
    test('merges 5k base + 80 incoming under 750ms', () {
      final base = [for (var i = 1; i <= 5000; i++) _msg(i)];
      final incoming = [
        _msg(5000, body: 'edited'),
        for (var i = 5001; i <= 5080; i++) _msg(i),
      ];
      final sw = Stopwatch()..start();
      final merged = mergeTicketMessages(base, incoming, prepend: false);
      sw.stop();
      expect(merged.length, 5080);
      expect(merged.last.id, 5080);
      expect(merged[4999].body, 'edited');
      expect(sw.elapsedMilliseconds, lessThan(750));
    });

    test('optimistic client_id replace stays O(n) friendly on large lists', () {
      final base = [
        for (var i = 1; i <= 2000; i++) _msg(i),
        _msg(-1, clientId: 'local-1', body: 'sending'),
      ];
      final server = _msg(2001, clientId: 'local-1', body: 'sending');
      final merged = mergeTicketMessages(base, [server], prepend: false);
      expect(merged.where((m) => m.clientId == 'local-1'), hasLength(1));
      expect(merged.last.id, 2001);
    });

    test('deleted tombstones remove by id from large list', () {
      final base = [for (var i = 1; i <= 1000; i++) _msg(i)];
      final merged = mergeTicketMessages(
        base,
        [_msg(500).copyWith(isDeleted: true)],
        prepend: false,
      );
      expect(merged.length, 999);
      expect(merged.any((m) => m.id == 500), isFalse);
    });
  });

  group('clampTicketMessages', () {
    test('keeps newest softCap and reports trimmed', () {
      final many = [for (var i = 1; i <= 600; i++) _msg(i)];
      final r = clampTicketMessages(many, softCap: 500);
      expect(r.trimmed, isTrue);
      expect(r.messages.length, 500);
      expect(r.messages.first.id, 101);
      expect(r.messages.last.id, 600);
    });

    test('no-op under softCap', () {
      final few = [for (var i = 1; i <= 10; i++) _msg(i)];
      final r = clampTicketMessages(few, softCap: 500);
      expect(r.trimmed, isFalse);
      expect(r.messages, same(few));
    });
  });

  group('SupportChatSessionCache LRU', () {
    test('evicts least-recently used when over maxEntries', () {
      for (var i = 1; i <= SupportChatSessionCache.maxEntries + 3; i++) {
        SupportChatSessionCache.put(
          i,
          SupportChatSyncSnapshot(messages: [_msg(i)]),
        );
      }
      expect(SupportChatSessionCache.debugSize, SupportChatSessionCache.maxEntries);
      expect(SupportChatSessionCache.peek(1), isNull);
      expect(SupportChatSessionCache.peek(4), isNotNull);
    });

    test('peek refreshes LRU so hot ticket is not evicted', () {
      for (var i = 1; i <= SupportChatSessionCache.maxEntries; i++) {
        SupportChatSessionCache.put(
          i,
          SupportChatSyncSnapshot(messages: [_msg(i)]),
        );
      }
      expect(SupportChatSessionCache.peek(1), isNotNull);
      SupportChatSessionCache.put(
        999,
        SupportChatSyncSnapshot(messages: [_msg(999)]),
      );
      expect(SupportChatSessionCache.peek(1), isNotNull);
      expect(SupportChatSessionCache.peek(2), isNull);
    });
  });

  group('SupportChatSyncEngine lifecycle', () {
    test('dispose clears listeners and ignores late emit path', () {
      var calls = 0;
      final engine = SupportChatSyncEngine(
        ticketId: 7,
        customerScope: true,
        foregroundPollInterval: const Duration(hours: 1),
        backgroundPollInterval: const Duration(hours: 1),
      );
      engine.addListener(() => calls++);
      engine.replaceMessages([_msg(1)]);
      expect(calls, 1);
      engine.dispose();
      engine.replaceMessages([_msg(2)]);
      expect(calls, 1);
      expect(engine.snapshot.messages.map((m) => m.id), [1]);
    });
  });
}
