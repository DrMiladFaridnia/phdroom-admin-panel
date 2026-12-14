// موتور همگام‌سازی چت تیکت — cursor sync + وضعیت زنده + dedupe + Optimistic.
// polling تطبیقی جایگزین WebSocket تا زیرساخت Channels اضافه شود.

import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart' show CommerceApiException;
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';

typedef SupportChatSyncListener = void Function();

/// سقف نرم پیام در حافظهٔ جلسه — قدیمی‌ترها با loadOlder دوباره می‌آیند.
const int kSupportMsgSoftCap = 500;

/// ادغام پیام‌های ورودی با لیست فعلی (dedupe با id و client_id) — O(n+m).
List<TicketMessageModel> mergeTicketMessages(
  List<TicketMessageModel> current,
  List<TicketMessageModel> incoming, {
  required bool prepend,
}) {
  final out = <TicketMessageModel>[
    for (final m in current)
      if (!m.isDeleted) m,
  ];
  final byId = <int, int>{};
  final byClient = <String, int>{};

  void reindex() {
    byId.clear();
    byClient.clear();
    for (var i = 0; i < out.length; i++) {
      final m = out[i];
      if (m.id > 0) byId[m.id] = i;
      if (m.clientId.isNotEmpty) byClient[m.clientId] = i;
    }
  }

  reindex();

  for (final m in incoming) {
    if (m.isDeleted) {
      final removeIdx = <int>{};
      if (m.id > 0) {
        final i = byId[m.id];
        if (i != null) removeIdx.add(i);
      }
      if (m.clientId.isNotEmpty) {
        final i = byClient[m.clientId];
        if (i != null) removeIdx.add(i);
      }
      if (removeIdx.isEmpty) continue;
      final sorted = removeIdx.toList()..sort((a, b) => b.compareTo(a));
      for (final i in sorted) {
        out.removeAt(i);
      }
      reindex();
      continue;
    }
    final clientIdx =
        m.clientId.isNotEmpty ? byClient[m.clientId] : null;
    if (clientIdx != null) {
      out[clientIdx] = m;
      reindex();
      continue;
    }
    final idIdx = m.id > 0 ? byId[m.id] : null;
    if (idIdx != null) {
      out[idIdx] = m;
      reindex();
      continue;
    }
    if (prepend) {
      out.insert(0, m);
    } else {
      out.add(m);
    }
    reindex();
  }
  out.sort((a, b) {
    final ac = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bc = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final c = ac.compareTo(bc);
    if (c != 0) return c;
    return a.id.compareTo(b.id);
  });
  return out;
}

/// نگه داشتن جدیدترین پیام‌ها وقتی از سقف نرم رد شدیم.
({List<TicketMessageModel> messages, bool trimmed}) clampTicketMessages(
  List<TicketMessageModel> messages, {
  int softCap = kSupportMsgSoftCap,
}) {
  if (messages.length <= softCap) {
    return (messages: messages, trimmed: false);
  }
  return (
    messages: messages.sublist(messages.length - softCap),
    trimmed: true,
  );
}

class SupportChatSyncSnapshot {
  const SupportChatSyncSnapshot({
    this.messages = const [],
    this.pinned = const [],
    this.live = const TicketLiveState(),
    this.hasMoreOlder = false,
    this.ticketStatus = '',
    this.loading = false,
    this.syncing = false,
    this.degraded = false,
    this.error,
  });

  final List<TicketMessageModel> messages;
  final List<TicketMessageModel> pinned;
  final TicketLiveState live;
  final bool hasMoreOlder;
  final String ticketStatus;
  final bool loading;
  final bool syncing;
  /// چند sync پشت‌سرهم شکست خورده (شبکهٔ ضعیف / آفلاین موقت).
  final bool degraded;
  final String? error;

  SupportChatSyncSnapshot copyWith({
    List<TicketMessageModel>? messages,
    List<TicketMessageModel>? pinned,
    TicketLiveState? live,
    bool? hasMoreOlder,
    String? ticketStatus,
    bool? loading,
    bool? syncing,
    bool? degraded,
    String? error,
    bool clearError = false,
  }) =>
      SupportChatSyncSnapshot(
        messages: messages ?? this.messages,
        pinned: pinned ?? this.pinned,
        live: live ?? this.live,
        hasMoreOlder: hasMoreOlder ?? this.hasMoreOlder,
        ticketStatus: ticketStatus ?? this.ticketStatus,
        loading: loading ?? this.loading,
        syncing: syncing ?? this.syncing,
        degraded: degraded ?? this.degraded,
        error: clearError ? null : (error ?? this.error),
      );
}

/// کش حافظه‌ای جلسه — LRU واقعی برای برگشت سریع به گفتگو.
class SupportChatSessionCache {
  SupportChatSessionCache._();
  static final Map<int, SupportChatSyncSnapshot> _byTicket = {};
  static final List<int> _lru = [];
  static const int maxEntries = 24;

  static SupportChatSyncSnapshot? peek(int ticketId) {
    final snap = _byTicket[ticketId];
    if (snap != null) _touch(ticketId);
    return snap;
  }

  static void put(int ticketId, SupportChatSyncSnapshot snap) {
    if (snap.messages.isEmpty && snap.loading) return;
    _byTicket[ticketId] = snap;
    _touch(ticketId);
    while (_byTicket.length > maxEntries && _lru.isNotEmpty) {
      final evict = _lru.removeAt(0);
      _byTicket.remove(evict);
    }
  }

  static void _touch(int ticketId) {
    _lru.remove(ticketId);
    _lru.add(ticketId);
  }

  static void invalidate(int ticketId) {
    _byTicket.remove(ticketId);
    _lru.remove(ticketId);
  }

  static void clear() {
    _byTicket.clear();
    _lru.clear();
  }

  /// فقط برای تست.
  static int get debugSize => _byTicket.length;
}

class SupportChatSyncEngine {
  SupportChatSyncEngine({
    required this.ticketId,
    required this.customerScope,
    SupportService? service,
    this.foregroundPollInterval = const Duration(seconds: 2),
    this.backgroundPollInterval = const Duration(seconds: 8),
  }) : _service = service ?? SupportService();

  final int ticketId;
  final bool customerScope;
  final Duration foregroundPollInterval;
  final Duration backgroundPollInterval;
  final SupportService _service;

  final _listeners = <SupportChatSyncListener>{};
  Timer? _poll;
  bool _disposed = false;
  bool _tickRunning = false;
  bool _foreground = true;
  int _tempSeq = 0;
  int _failStreak = 0;

  SupportChatSyncSnapshot _snap = const SupportChatSyncSnapshot(loading: true);
  SupportChatSyncSnapshot get snapshot => _snap;

  void addListener(SupportChatSyncListener fn) => _listeners.add(fn);
  void removeListener(SupportChatSyncListener fn) => _listeners.remove(fn);

  /// [clampOldest]: فقط وقتی پیام تازه به انتهای لیست اضافه می‌شود.
  /// برای loadOlder خاموش است تا تاریخچهٔ تازه بارشده دور ریخته نشود.
  void _emit(SupportChatSyncSnapshot next, {bool clampOldest = true}) {
    if (_disposed) return;
    var out = next;
    if (clampOldest) {
      final clamped = clampTicketMessages(next.messages);
      if (clamped.trimmed) {
        out = next.copyWith(
          messages: clamped.messages,
          hasMoreOlder: true,
        );
      }
    }
    _snap = out;
    SupportChatSessionCache.put(ticketId, out);
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  Duration get _basePollInterval =>
      _foreground ? foregroundPollInterval : backgroundPollInterval;

  /// backoff نمایی روی شبکهٔ ضعیف (حداکثر ×۸).
  Duration get _pollInterval {
    final base = _basePollInterval;
    if (_failStreak <= 0) return base;
    final shift = min(3, _failStreak);
    return base * (1 << shift);
  }

  void _restartPoll() {
    _poll?.cancel();
    if (_disposed) return;
    _poll = Timer.periodic(_pollInterval, (_) => unawaited(tick()));
  }

  void _noteSyncOk() {
    final wasFailing = _failStreak > 0;
    _failStreak = 0;
    if (wasFailing) _restartPoll();
  }

  void _noteSyncFail() {
    _failStreak = min(8, _failStreak + 1);
    final becameDegraded = !_snap.degraded;
    if (becameDegraded) {
      _snap = _snap.copyWith(degraded: true);
      SupportChatSessionCache.put(ticketId, _snap);
      for (final fn in List.of(_listeners)) {
        fn();
      }
    }
    _restartPoll();
  }

  /// وقتی اپ به پس‌زمینه می‌رود poll کندتر می‌شود؛ با بازگشت فوراً sync.
  void setForeground(bool value) {
    if (_disposed || _foreground == value) return;
    _foreground = value;
    _restartPoll();
    if (value) unawaited(forceSync());
  }

  Future<void> start() async {
    final cached = SupportChatSessionCache.peek(ticketId);
    if (cached != null && cached.messages.isNotEmpty) {
      _emit(cached.copyWith(loading: false, clearError: true));
    }
    await bootstrap();
    _restartPoll();
  }

  void stop() {
    _poll?.cancel();
    _poll = null;
  }

  void dispose() {
    _disposed = true;
    stop();
    _listeners.clear();
  }

  int? get _maxServerId {
    var max = 0;
    for (final m in _snap.messages) {
      if (m.id > max) max = m.id;
    }
    return max > 0 ? max : null;
  }

  int? get _minServerId {
    int? min;
    for (final m in _snap.messages) {
      if (m.id <= 0) continue;
      if (min == null || m.id < min) min = m.id;
    }
    return min;
  }

  bool _deliveryMarksChanged(TicketLiveState a, TicketLiveState b) =>
      a.peerLastReadAt != b.peerLastReadAt ||
      a.peerLastDeliveredAt != b.peerLastDeliveredAt;

  List<TicketMessageModel> _withStatuses(
    List<TicketMessageModel> list,
    TicketLiveState live,
  ) {
    return [
      for (final m in list)
        m.copyWith(
          sendStatus: m.resolveStatus(
            live,
            mine: customerScope ? m.fromCustomer : !m.fromCustomer,
          ),
        ),
    ];
  }

  List<TicketMessageModel> _mergeIncoming(
    List<TicketMessageModel> incoming, {
    required bool prepend,
  }) =>
      mergeTicketMessages(_snap.messages, incoming, prepend: prepend);

  Future<void> bootstrap() async {
    if (_disposed) return;
    final hadCache = _snap.messages.isNotEmpty;
    if (!hadCache) {
      _emit(_snap.copyWith(loading: true, clearError: true));
    }
    try {
      final sync = await _service.syncMessages(ticketId, latest: true, limit: 50);
      if (_disposed) return;
      final live = sync.state;
      // پیام‌های محلی sending/failed را حفظ کن تا با bootstrap پاک نشوند
      final pendingLocal = [
        for (final m in _snap.messages)
          if (m.sendStatus == TicketMessageSendStatus.sending ||
              m.sendStatus == TicketMessageSendStatus.failed)
            m,
      ];
      final merged = _withStatuses(
        mergeTicketMessages(
          sync.messages.where((m) => !m.isDeleted).toList(),
          pendingLocal,
          prepend: false,
        ),
        live,
      );
      _failStreak = 0;
      _emit(
        SupportChatSyncSnapshot(
          messages: merged,
          pinned: sync.pinned,
          live: live,
          hasMoreOlder: sync.hasMore,
          ticketStatus: sync.ticketStatus,
          loading: false,
          degraded: false,
        ),
      );
    } catch (e) {
      if (_disposed) return;
      _noteSyncFail();
      _emit(
        _snap.copyWith(
          loading: false,
          degraded: true,
          error: e is DioException ? 'خطا در بارگذاری گفتگو' : e.toString(),
        ),
      );
    }
  }

  /// همگام‌سازی فوری (reconnect / resume).
  Future<void> forceSync() async {
    if (_disposed) return;
    await tick(force: true);
  }

  Future<void> tick({bool force = false}) async {
    if (_disposed || _snap.loading) return;
    if (_tickRunning && !force) return;
    _tickRunning = true;
    try {
      final after = _maxServerId;
      final sync = await _service.syncMessages(
        ticketId,
        afterId: after,
        limit: 50,
        markRead: true,
      );
      if (_disposed) return;
      final incoming = sync.messages;
      final marksChanged = _deliveryMarksChanged(_snap.live, sync.state);
      final List<TicketMessageModel> merged;
      if (incoming.isEmpty && !marksChanged) {
        // فقط typing/presence عوض شده — وضعیت تک‌تک پیام‌ها را دوباره نساز
        merged = _snap.messages;
      } else if (incoming.isEmpty) {
        merged = _withStatuses(_snap.messages, sync.state);
      } else {
        merged = _withStatuses(
          _mergeIncoming(incoming, prepend: false),
          sync.state,
        );
      }
      _noteSyncOk();
      _emit(
        _snap.copyWith(
          messages: merged,
          pinned: sync.pinned,
          live: sync.state,
          ticketStatus: sync.ticketStatus.isNotEmpty
              ? sync.ticketStatus
              : _snap.ticketStatus,
          degraded: false,
          clearError: true,
        ),
      );
    } catch (_) {
      // خطاهای موقت sync بی‌صدا — Optimistic و UI می‌مانند؛ backoff فعال می‌شود
      if (!_disposed) _noteSyncFail();
    } finally {
      _tickRunning = false;
    }
  }

  Future<bool> loadOlder() async {
    final before = _minServerId;
    if (before == null || !_snap.hasMoreOlder) return false;
    _emit(_snap.copyWith(syncing: true));
    try {
      final sync = await _service.syncMessages(
        ticketId,
        beforeId: before,
        limit: 40,
        markRead: false,
      );
      if (_disposed) return false;
      final merged = _withStatuses(
        _mergeIncoming(sync.messages, prepend: true),
        _snap.live,
      );
      _emit(
        _snap.copyWith(
          messages: merged,
          hasMoreOlder: sync.hasMore,
          syncing: false,
        ),
        clampOldest: false,
      );
      return sync.messages.isNotEmpty;
    } catch (_) {
      if (!_disposed) {
        _emit(_snap.copyWith(syncing: false), clampOldest: false);
      }
      return false;
    }
  }

  String _newClientId() {
    final r = Random();
    final t = DateTime.now().microsecondsSinceEpoch;
    return 'c$t-${r.nextInt(1 << 32).toRadixString(16)}';
  }

  /// آخرین خطای ارسال (برای toast در UI).
  String? lastSendError;

  void _markFailed(String clientId) {
    _emit(
      _snap.copyWith(
        messages: [
          for (final m in _snap.messages)
            if (m.clientId == clientId)
              m.copyWith(sendStatus: TicketMessageSendStatus.failed)
            else
              m,
        ],
      ),
    );
  }

  /// درج فوری پیام متنی + ارسال به سرور؛ در خطا status=failed.
  Future<TicketMessageModel?> sendTextOptimistic({
    required String body,
    required String senderName,
    int? replyToId,
    TicketMessageReplyPreview? replyPreview,
  }) async {
    lastSendError = null;
    final clientId = _newClientId();
    final tempId = --_tempSeq;
    final local = TicketMessageModel(
      id: tempId,
      body: body,
      senderName: senderName,
      senderType: customerScope ? 'customer' : 'staff',
      replyToId: replyToId,
      replyPreview: replyPreview,
      clientId: clientId,
      canEdit: true,
      canDelete: true,
      createdAt: DateTime.now(),
      sendStatus: TicketMessageSendStatus.sending,
    );
    _emit(
      _snap.copyWith(
        messages: _withStatuses([..._snap.messages, local], _snap.live),
      ),
    );
    try {
      final created = await _service.sendMessage(
        ticketId,
        body,
        replyToId: replyToId,
        clientId: clientId,
      );
      if (_disposed) return created;
      final merged = _withStatuses(
        _mergeIncoming([created.copyWith(clientId: clientId)], prepend: false),
        _snap.live,
      );
      _emit(_snap.copyWith(messages: merged, clearError: true));
      return created;
    } on CommerceApiException catch (e) {
      if (_disposed) return null;
      lastSendError = e.message;
      _markFailed(clientId);
      return null;
    } catch (e) {
      if (_disposed) return null;
      lastSendError = 'ارسال پیام انجام نشد.';
      _markFailed(clientId);
      return null;
    }
  }

  /// Optimistic برای تصویر/صوت — placeholder تا پاسخ سرور.
  Future<TicketMessageModel?> sendMediaOptimistic({
    required MultipartFile file,
    required String mediaType,
    int? replyToId,
    TicketMessageReplyPreview? replyPreview,
    int? voiceDuration,
    String body = '',
  }) async {
    lastSendError = null;
    final clientId = _newClientId();
    final tempId = --_tempSeq;
    final local = TicketMessageModel(
      id: tempId,
      body: body,
      senderName: '',
      senderType: customerScope ? 'customer' : 'staff',
      mediaType: mediaType,
      attachmentUrl: '',
      voiceDuration: voiceDuration,
      replyToId: replyToId,
      replyPreview: replyPreview,
      clientId: clientId,
      canEdit: false,
      canDelete: true,
      createdAt: DateTime.now(),
      sendStatus: TicketMessageSendStatus.sending,
    );
    _emit(
      _snap.copyWith(
        messages: _withStatuses([..._snap.messages, local], _snap.live),
      ),
    );
    try {
      final created = await _service.sendMediaMessage(
        ticketId,
        file: file,
        mediaType: mediaType,
        body: body,
        replyToId: replyToId,
        voiceDuration: voiceDuration,
        clientId: clientId,
      );
      if (_disposed) return created;
      final merged = _withStatuses(
        _mergeIncoming([created.copyWith(clientId: clientId)], prepend: false),
        _snap.live,
      );
      _emit(_snap.copyWith(messages: merged, clearError: true));
      return created;
    } on CommerceApiException catch (e) {
      if (_disposed) return null;
      lastSendError = e.message;
      _markFailed(clientId);
      return null;
    } catch (_) {
      if (_disposed) return null;
      lastSendError = 'ارسال فایل انجام نشد.';
      _markFailed(clientId);
      return null;
    }
  }

  Future<TicketMessageModel?> retryFailed(TicketMessageModel failed) async {
    if (failed.sendStatus != TicketMessageSendStatus.failed) return null;
    if (failed.isImage || failed.isVoice || failed.mediaType.isNotEmpty) {
      // فایل رسانه در حافظه نیست — حذف placeholder و اجازهٔ ارسال دوباره
      _emit(
        _snap.copyWith(
          messages: [
            for (final m in _snap.messages)
              if (m.clientId != failed.clientId && m.id != failed.id) m,
          ],
        ),
      );
      return null;
    }
    final clientId =
        failed.clientId.isNotEmpty ? failed.clientId : _newClientId();
    final pending = failed.copyWith(
      sendStatus: TicketMessageSendStatus.sending,
      clientId: clientId,
    );
    _emit(
      _snap.copyWith(
        messages: [
          for (final m in _snap.messages)
            if ((failed.clientId.isNotEmpty && m.clientId == failed.clientId) ||
                (failed.id != 0 && m.id == failed.id))
              pending
            else
              m,
        ],
      ),
    );
    try {
      final created = await _service.sendMessage(
        ticketId,
        failed.body,
        replyToId: failed.replyToId,
        clientId: clientId,
      );
      if (_disposed) return created;
      final merged = _withStatuses(
        _mergeIncoming([created.copyWith(clientId: clientId)], prepend: false),
        _snap.live,
      );
      _emit(_snap.copyWith(messages: merged));
      return created;
    } catch (_) {
      if (_disposed) return null;
      _emit(
        _snap.copyWith(
          messages: [
            for (final m in _snap.messages)
              if (m.clientId == clientId)
                m.copyWith(sendStatus: TicketMessageSendStatus.failed)
              else
                m,
          ],
        ),
      );
      return null;
    }
  }

  void upsertLocal(TicketMessageModel m) {
    final merged = _withStatuses(
      _mergeIncoming([m], prepend: false),
      _snap.live,
    );
    _emit(_snap.copyWith(messages: merged));
  }

  void replaceMessages(List<TicketMessageModel> list) {
    _emit(
      _snap.copyWith(
        messages: _withStatuses(
          list.where((m) => !m.isDeleted).toList(),
          _snap.live,
        ),
      ),
    );
  }

  Future<void> notifyTyping({required bool active, String mode = 'text'}) async {
    try {
      await _service.sendTyping(ticketId, active: active, mode: mode);
    } catch (_) {}
  }
}
