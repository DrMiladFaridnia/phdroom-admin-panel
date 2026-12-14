// lib/app/models/support/support_models.dart
// مدل‌های دیتای سیستم تیکت — نگاشت مستقیم پاسخ‌های API بک‌اند (`support`).
// صفحهٔ ادمین و صفحهٔ مشتری از همین مدل‌ها استفاده می‌کنند؛ هیچ محاسبه‌ای در UI.

/// وضعیت‌های تیکت (مطابق `TicketStatus` در بک‌اند).
class TicketStatuses {
  static const open = 'open';
  static const inProgress = 'in_progress';
  static const waiting = 'waiting';
  static const resolved = 'resolved';
  static const closed = 'closed';

  /// برچسب فارسی — برای زمانی که `status_display` سرور موجود نیست.
  static String fa(String status) => const {
    open: 'باز',
    inProgress: 'در حال بررسی',
    waiting: 'در انتظار پاسخ',
    resolved: 'حل‌شده',
    closed: 'بسته‌شده',
  }[status] ??
  status;
}

/// گیرندهٔ تیکت (مطابق `TicketRecipient` در بک‌اند) — مسیر گفت‌وگو.
class TicketRecipients {
  static const support = 'support';
  static const mediator = 'mediator';
  static const counselor = 'counselor';
  static const developer = 'developer';

  static const all = <String>[support, mediator, counselor, developer];

  /// برچسب فارسی — برای زمانی که `recipient_display` سرور موجود نیست.
  static String fa(String recipient) => const {
    support: 'پشتیبانی',
    mediator: 'واسط',
    counselor: 'مشاور',
    developer: 'توسعه‌دهنده',
  }[recipient] ??
  recipient;
}

class TicketCategoryModel {
  const TicketCategoryModel({
    this.id = 0,
    this.name = '',
    this.code = '',
    this.description = '',
    this.isActive = true,
    this.centerId = -1,
    this.regionId = -1,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String code;
  final String description;
  final bool isActive;
  final int centerId;
  final int regionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isGlobal => centerId <= 0 && regionId <= 0;

  factory TicketCategoryModel.fromJson(Map<String, dynamic> j) =>
      TicketCategoryModel(
        id: _i(j['id']),
        name: _s(j['name']),
        code: _s(j['code']),
        description: _s(j['description']),
        isActive: j['is_active'] != false,
        centerId: _iOr(j['center_id'], -1),
        regionId: _iOr(j['region_id'], -1),
        createdAt: _dt(j['created_at']),
        updatedAt: _dt(j['updated_at']),
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'code': code,
    if (description.isNotEmpty) 'description': description,
    'is_active': isActive,
  };
}

class TicketMessageReplyPreview {
  const TicketMessageReplyPreview({
    this.id = 0,
    this.body = '',
    this.senderName = '',
    this.mediaType = '',
  });

  final int id;
  final String body;
  final String senderName;
  final String mediaType;

  factory TicketMessageReplyPreview.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const TicketMessageReplyPreview();
    return TicketMessageReplyPreview(
      id: _i(j['id']),
      body: _s(j['body']),
      senderName: supportPersonName(_s(j['sender_name'])),
      mediaType: _s(j['media_type']),
    );
  }
}

/// وضعیت ارسال محلی / همگام با سرور برای Optimistic UI.
enum TicketMessageSendStatus {
  /// هنوز روی سرور نیست
  sending,

  /// روی سرور ثبت شد
  sent,

  /// طرف مقابل دریافت کرد (watermark delivered)
  delivered,

  /// طرف مقابل خواند (watermark read)
  read,

  /// ارسال ناموفق — قابل Retry
  failed,
}

class TicketLiveState {
  const TicketLiveState({
    this.peerOnline = false,
    this.peerLastSeenAt,
    this.peerTyping = false,
    this.peerRecording = false,
    this.peerUploading = false,
    this.peerLastReadAt,
    this.peerLastDeliveredAt,
    this.serverTime,
  });

  final bool peerOnline;
  final DateTime? peerLastSeenAt;
  final bool peerTyping;
  final bool peerRecording;
  final bool peerUploading;
  final DateTime? peerLastReadAt;
  final DateTime? peerLastDeliveredAt;
  final DateTime? serverTime;

  factory TicketLiveState.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const TicketLiveState();
    return TicketLiveState(
      peerOnline: j['peer_online'] == true,
      peerLastSeenAt: _dt(j['peer_last_seen_at']),
      peerTyping: j['peer_typing'] == true,
      peerRecording: j['peer_recording'] == true,
      peerUploading: j['peer_uploading'] == true,
      peerLastReadAt: _dt(j['peer_last_read_at']),
      peerLastDeliveredAt: _dt(j['peer_last_delivered_at']),
      serverTime: _dt(j['server_time']),
    );
  }
}

/// نتیجهٔ endpoint همگام‌سازی چت.
class TicketSyncResult {
  const TicketSyncResult({
    this.messages = const [],
    this.pinned = const [],
    this.hasMore = false,
    this.state = const TicketLiveState(),
    this.ticketStatus = '',
  });

  final List<TicketMessageModel> messages;
  final List<TicketMessageModel> pinned;
  final bool hasMore;
  final TicketLiveState state;
  final String ticketStatus;
}

class TicketMessageSearchHit {
  const TicketMessageSearchHit({
    required this.message,
    this.snippet = '',
    this.messageId = 0,
  });

  final TicketMessageModel message;
  final String snippet;
  final int messageId;

  factory TicketMessageSearchHit.fromJson(Map<String, dynamic> j) {
    final raw = j['message'];
    final msg = raw is Map
        ? TicketMessageModel.fromJson(Map<String, dynamic>.from(raw))
        : const TicketMessageModel();
    return TicketMessageSearchHit(
      message: msg,
      snippet: _s(j['snippet']),
      messageId: _iOr(j['message_id'], msg.id),
    );
  }
}

class TicketMessageModel {
  const TicketMessageModel({
    this.id = 0,
    this.body = '',
    this.isInternal = false,
    this.senderName = '',
    this.senderType = 'staff',
    this.mediaType = '',
    this.attachmentUrl = '',
    this.voiceDuration,
    this.replyToId,
    this.replyPreview,
    this.clientId = '',
    this.isDeleted = false,
    this.isEdited = false,
    this.isPinned = false,
    this.isForwarded = false,
    this.forwardedFromId,
    this.canEdit = false,
    this.canDelete = false,
    this.canDeleteForEveryone = false,
    this.editedAt,
    this.pinnedAt,
    this.createdAt,
    this.updatedAt,
    this.sendStatus,
  });

  final int id;
  final String body;
  final bool isInternal;
  final String senderName;

  /// `staff` یا `customer` — برای جهت‌دهی حباب چت.
  final String senderType;

  /// خالی | `image` | `voice`
  final String mediaType;
  final String attachmentUrl;
  final int? voiceDuration;
  final int? replyToId;
  final TicketMessageReplyPreview? replyPreview;
  final String clientId;
  final bool isDeleted;
  final bool isEdited;
  final bool isPinned;
  final bool isForwarded;
  final int? forwardedFromId;
  final bool canEdit;
  final bool canDelete;
  final bool canDeleteForEveryone;
  final DateTime? editedAt;
  final DateTime? pinnedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// وضعیت محلی ارسال؛ برای پیام‌های سروری از live state محاسبه می‌شود.
  final TicketMessageSendStatus? sendStatus;

  bool get fromCustomer => senderType == 'customer';
  /// نوع رسانه؛ URL ممکن است هنوز خالی باشد (Optimistic در حال ارسال).
  bool get isImage => mediaType == 'image';
  bool get isVoice => mediaType == 'voice';
  bool get hasMediaUrl => attachmentUrl.isNotEmpty;
  bool get hasReply => replyToId != null && (replyPreview?.id ?? 0) > 0;
  bool get isLocalOnly => id <= 0;

  factory TicketMessageModel.fromJson(Map<String, dynamic> j) {
    final replyRaw = j['reply_preview'];
    return TicketMessageModel(
      id: _i(j['id']),
      body: _s(j['body']),
      isInternal: j['is_internal'] == true,
      senderName: supportPersonName(_s(j['sender_name'])),
      senderType: _s(j['sender_type']).isEmpty ? 'staff' : _s(j['sender_type']),
      mediaType: _s(j['media_type']),
      attachmentUrl: _s(j['attachment_url']),
      voiceDuration: j['voice_duration'] == null ? null : _i(j['voice_duration']),
      replyToId: j['reply_to'] == null ? null : _i(j['reply_to']),
      replyPreview: replyRaw is Map<String, dynamic>
          ? TicketMessageReplyPreview.fromJson(replyRaw)
          : null,
      clientId: _s(j['client_id']),
      isDeleted: j['is_deleted'] == true,
      isEdited: j['is_edited'] == true,
      isPinned: j['is_pinned'] == true,
      isForwarded: j['is_forwarded'] == true,
      forwardedFromId:
          j['forwarded_from'] == null ? null : _i(j['forwarded_from']),
      canEdit: j['can_edit'] == true,
      canDelete: j['can_delete'] == true,
      canDeleteForEveryone: j['can_delete_for_everyone'] == true,
      editedAt: _dt(j['edited_at']),
      pinnedAt: _dt(j['pinned_at']),
      createdAt: _dt(j['created_at']),
      updatedAt: _dt(j['updated_at']),
      sendStatus: TicketMessageSendStatus.sent,
    );
  }

  TicketMessageModel copyWith({
    int? id,
    String? body,
    bool? isInternal,
    String? senderName,
    String? senderType,
    String? mediaType,
    String? attachmentUrl,
    int? voiceDuration,
    int? replyToId,
    TicketMessageReplyPreview? replyPreview,
    String? clientId,
    bool? isDeleted,
    bool? isEdited,
    bool? isPinned,
    bool? isForwarded,
    int? forwardedFromId,
    bool? canEdit,
    bool? canDelete,
    bool? canDeleteForEveryone,
    DateTime? editedAt,
    DateTime? pinnedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    TicketMessageSendStatus? sendStatus,
  }) =>
      TicketMessageModel(
        id: id ?? this.id,
        body: body ?? this.body,
        isInternal: isInternal ?? this.isInternal,
        senderName: senderName ?? this.senderName,
        senderType: senderType ?? this.senderType,
        mediaType: mediaType ?? this.mediaType,
        attachmentUrl: attachmentUrl ?? this.attachmentUrl,
        voiceDuration: voiceDuration ?? this.voiceDuration,
        replyToId: replyToId ?? this.replyToId,
        replyPreview: replyPreview ?? this.replyPreview,
        clientId: clientId ?? this.clientId,
        isDeleted: isDeleted ?? this.isDeleted,
        isEdited: isEdited ?? this.isEdited,
        isPinned: isPinned ?? this.isPinned,
        isForwarded: isForwarded ?? this.isForwarded,
        forwardedFromId: forwardedFromId ?? this.forwardedFromId,
        canEdit: canEdit ?? this.canEdit,
        canDelete: canDelete ?? this.canDelete,
        canDeleteForEveryone:
            canDeleteForEveryone ?? this.canDeleteForEveryone,
        editedAt: editedAt ?? this.editedAt,
        pinnedAt: pinnedAt ?? this.pinnedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        sendStatus: sendStatus ?? this.sendStatus,
      );

  /// Sent / Delivered / Read بر اساس واترمارک طرف مقابل.
  TicketMessageSendStatus resolveStatus(TicketLiveState? live, {required bool mine}) {
    if (sendStatus == TicketMessageSendStatus.sending ||
        sendStatus == TicketMessageSendStatus.failed) {
      return sendStatus!;
    }
    if (!mine || id <= 0) {
      return sendStatus ?? TicketMessageSendStatus.sent;
    }
    final created = createdAt;
    if (created == null || live == null) {
      return TicketMessageSendStatus.sent;
    }
    final readAt = live.peerLastReadAt;
    if (readAt != null && !readAt.isBefore(created)) {
      return TicketMessageSendStatus.read;
    }
    final deliveredAt = live.peerLastDeliveredAt;
    if (deliveredAt != null && !deliveredAt.isBefore(created)) {
      return TicketMessageSendStatus.delivered;
    }
    return TicketMessageSendStatus.sent;
  }
}

class TicketAssignmentModel {
  const TicketAssignmentModel({
    this.id = 0,
    this.assignedTo = 0,
    this.assignedToName = '',
    this.assignedBy = 0,
    this.assignedByName = '',
    this.isActive = false,
    this.assignedAt,
    this.endedAt,
  });

  final int id;
  final int assignedTo;
  final String assignedToName;
  final int assignedBy;
  final String assignedByName;
  final bool isActive;
  final DateTime? assignedAt;
  final DateTime? endedAt;

  factory TicketAssignmentModel.fromJson(Map<String, dynamic> j) =>
      TicketAssignmentModel(
        id: _i(j['id']),
        assignedTo: _i(j['assigned_to']),
        assignedToName: _s(j['assigned_to_name']),
        assignedBy: _i(j['assigned_by']),
        assignedByName: _s(j['assigned_by_name']),
        isActive: j['is_active'] == true,
        assignedAt: _dt(j['assigned_at']),
        endedAt: _dt(j['ended_at']),
      );
}

class TicketStatusHistoryModel {
  const TicketStatusHistoryModel({
    this.id = 0,
    this.oldStatus = '',
    this.newStatus = '',
    this.oldStatusDisplay = '',
    this.newStatusDisplay = '',
    this.changedByName = '',
    this.note = '',
    this.createdAt,
  });

  final int id;
  final String oldStatus;
  final String newStatus;
  final String oldStatusDisplay;
  final String newStatusDisplay;
  final String changedByName;
  final String note;
  final DateTime? createdAt;

  factory TicketStatusHistoryModel.fromJson(Map<String, dynamic> j) =>
      TicketStatusHistoryModel(
        id: _i(j['id']),
        oldStatus: _s(j['old_status']),
        newStatus: _s(j['new_status']),
        oldStatusDisplay: _s(j['old_status_display']),
        newStatusDisplay: _s(j['new_status_display']),
        changedByName: _s(j['changed_by_name']),
        note: _s(j['note']),
        createdAt: _dt(j['created_at']),
      );
}

class TicketModel {
  const TicketModel({
    this.id = 0,
    this.subject = '',
    this.status = TicketStatuses.open,
    this.statusDisplay = '',
    this.recipient = TicketRecipients.support,
    this.recipientDisplay = '',
    this.categoryId,
    this.categoryName = '',
    this.customerId,
    this.customerLabel = '',
    this.centerId = -1,
    this.regionId = -1,
    this.assigneeName = '',
    this.description = '',
    this.messagesCount = 0,
    this.lastMessageAt,
    this.lastMessageBody = '',
    this.unreadCount = 0,
    this.lastUnreadBody = '',
    this.lastUnreadAt,
    this.isInboxPinned = false,
    this.isArchived = false,
    this.peerOnline = false,
    this.peerTyping = false,
    this.peerRecording = false,
    this.peerUploading = false,
    this.createdAt,
    this.updatedAt,
    this.closedAt,
  });

  final int id;
  final String subject;
  final String status;
  final String statusDisplay;
  final String recipient;
  final String recipientDisplay;
  final int? categoryId;
  final String categoryName;
  final int? customerId;
  final String customerLabel;
  final int centerId;
  final int regionId;
  final String assigneeName;

  /// فقط در پاسخ جزئیات presence دارد (لیست خالی است).
  final String description;
  final int messagesCount;
  final DateTime? lastMessageAt;
  final String lastMessageBody;

  /// شمارش/پیش‌نمایش پیام خوانده‌نشده — از لیست تیکت و `tickets/unread/`.
  final int unreadCount;
  final String lastUnreadBody;
  final DateTime? lastUnreadAt;
  final bool isInboxPinned;
  final bool isArchived;
  final bool peerOnline;
  final bool peerTyping;
  final bool peerRecording;
  final bool peerUploading;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? closedAt;

  String get statusLabel =>
      statusDisplay.isNotEmpty ? statusDisplay : TicketStatuses.fa(status);

  String get recipientLabel =>
      recipientDisplay.isNotEmpty ? recipientDisplay : TicketRecipients.fa(recipient);

  bool get isDeveloperTicket => recipient == TicketRecipients.developer;

  bool get isPrivateThread =>
      recipient == TicketRecipients.mediator ||
      recipient == TicketRecipients.counselor;

  bool get isClosed => status == TicketStatuses.closed;
  bool get isReopenable =>
      status == TicketStatuses.closed || status == TicketStatuses.resolved;

  /// نام شخص برای بالای فهرست. خالی اگر نباشد — بدون کد و بدون شناسه.
  String personName({required bool customerScope}) {
    final raw = customerScope ? assigneeName : customerLabel;
    return supportPersonName(raw);
  }

  /// عنوان تیکت برای زیرِ نام. عبارت‌های انگلیسیِ شناخته‌شده فارسی می‌شوند.
  String get displaySubject => supportFaPhrase(subject);

  /// عنوان لیست/هدر: اسم طرف مقابل، وگرنه عنوان تیکت. هرگز کد یا شناسه.
  String listPeerTitle({required bool customerScope}) {
    final person = personName(customerScope: customerScope);
    if (person.isNotEmpty) return person;
    if (isPrivateThread && recipientLabel.trim().isNotEmpty) {
      return recipientLabel.trim();
    }
    return displaySubject;
  }

  factory TicketModel.fromJson(Map<String, dynamic> j) => TicketModel(
    id: _i(j['id']),
    subject: supportFaPhrase(_s(j['subject'])),
    status: _s(j['status']).isEmpty ? TicketStatuses.open : _s(j['status']),
    statusDisplay: supportFaPhrase(_s(j['status_display'])),
    recipient: _s(j['recipient']).isEmpty ? TicketRecipients.support : _s(j['recipient']),
    recipientDisplay: supportFaPhrase(_s(j['recipient_display'])),
    categoryId: j['category'] == null ? null : _i(j['category']),
    categoryName: _s(j['category_name']),
    customerId: j['customer'] == null ? null : _i(j['customer']),
    customerLabel: supportPersonName(_s(j['customer_label'])),
    centerId: _iOr(j['center_id'], -1),
    regionId: _iOr(j['region_id'], -1),
    assigneeName: supportPersonName(_s(j['assignee_name'])),
    description: _s(j['description']),
    messagesCount: _iOr(j['messages_count'], 0),
    lastMessageAt: _dt(j['last_message_at']),
    lastMessageBody: _s(j['last_message_body']),
    unreadCount: _iOr(j['unread_count'], 0),
    lastUnreadBody: _s(j['last_unread_body']),
    lastUnreadAt: _dt(j['last_unread_at']),
    isInboxPinned: j['is_inbox_pinned'] == true,
    isArchived: j['is_archived'] == true,
    peerOnline: j['peer_online'] == true,
    peerTyping: j['peer_typing'] == true,
    peerRecording: j['peer_recording'] == true,
    peerUploading: j['peer_uploading'] == true,
    createdAt: _dt(j['created_at']),
    updatedAt: _dt(j['updated_at']),
    closedAt: _dt(j['closed_at']),
  );

  /// پیش‌نمایش زیرعنوان لیست گفتگو.
  String get previewBody {
    if (unreadCount > 0 && lastUnreadBody.trim().isNotEmpty) {
      return lastUnreadBody.trim();
    }
    final last = lastMessageBody.trim();
    if (last.isNotEmpty) return last;
    return description.trim();
  }

  TicketModel copyWith({
    String? status,
    String? statusDisplay,
    int? unreadCount,
    String? lastUnreadBody,
    DateTime? lastUnreadAt,
    bool? isInboxPinned,
    bool? isArchived,
    bool? peerOnline,
    bool? peerTyping,
    bool? peerRecording,
    bool? peerUploading,
    DateTime? closedAt,
    bool clearUnread = false,
  }) =>
      TicketModel(
        id: id,
        subject: subject,
        status: status ?? this.status,
        statusDisplay: statusDisplay ?? this.statusDisplay,
        recipient: recipient,
        recipientDisplay: recipientDisplay,
        categoryId: categoryId,
        categoryName: categoryName,
        customerId: customerId,
        customerLabel: customerLabel,
        centerId: centerId,
        regionId: regionId,
        assigneeName: assigneeName,
        description: description,
        messagesCount: messagesCount,
        lastMessageAt: lastMessageAt,
        lastMessageBody: lastMessageBody,
        unreadCount: clearUnread ? 0 : (unreadCount ?? this.unreadCount),
        lastUnreadBody:
            clearUnread ? '' : (lastUnreadBody ?? this.lastUnreadBody),
        lastUnreadAt: clearUnread ? null : (lastUnreadAt ?? this.lastUnreadAt),
        isInboxPinned: isInboxPinned ?? this.isInboxPinned,
        isArchived: isArchived ?? this.isArchived,
        peerOnline: peerOnline ?? this.peerOnline,
        peerTyping: peerTyping ?? this.peerTyping,
        peerRecording: peerRecording ?? this.peerRecording,
        peerUploading: peerUploading ?? this.peerUploading,
        createdAt: createdAt,
        updatedAt: updatedAt,
        closedAt: closedAt ?? this.closedAt,
      );
}

// ── کمک‌متدهای پارس امن (بدون وابستگی به کتابخانهٔ خارجی) ──
String _s(dynamic v) => v?.toString() ?? '';

int _i(dynamic v) => _iOr(v, 0);

int _iOr(dynamic v, int fallback) {
  if (v == null) return fallback;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

/// نام نمایشی بدون کد متقاضی و بدون شناسه. اگر فقط کد/شناسه باشد، خالی.
String supportPersonName(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  if (RegExp(
    r'^(متقاضی|کاربر|مشتری|user|customer)\s*#?\s*\d+$',
    caseSensitive: false,
  ).hasMatch(t)) {
    return '';
  }
  if (RegExp(r'^#?\d+$').hasMatch(t)) return '';
  final coded = RegExp(r'^[A-Za-z0-9_-]{2,}\s*[-–—]\s*(.*)$').firstMatch(t);
  if (coded != null) return (coded.group(1) ?? '').trim();
  return t;
}

/// برچسب‌های انگلیسیِ مانده در داده را به فارسی برمی‌گرداند.
String supportFaPhrase(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  const known = {
    'real ticket': 'تیکت پشتیبانی',
    'support ticket': 'تیکت پشتیبانی',
    'new ticket': 'تیکت جدید',
    'ticket': 'تیکت',
    'open': 'باز',
    'in progress': 'در حال بررسی',
    'in_progress': 'در حال بررسی',
    'waiting': 'در انتظار پاسخ',
    'resolved': 'حل‌شده',
    'closed': 'بسته‌شده',
    'developer': 'توسعه‌دهنده',
    'mediator': 'واسط',
    'counselor': 'مشاور',
    'support': 'پشتیبانی',
  };
  return known[t.toLowerCase()] ?? t;
}
