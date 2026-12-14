// lib/app/services/services/support/support_service.dart
// سرویس سیستم تیکت — هم سمت ادمین و هم سمت مشتری از همین endpointها
// (`/api/v1/support/`) استفاده می‌کند. دامنهٔ Tenant (center_id/region_id)
// برای عملیات نوشتنی همراه درخواست ارسال می‌شود؛ بک‌اند آن را با نقش کاربر
// می‌سنجد و لیست را از خودِ عضویت استخراج می‌کند.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' show Paged;
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class SupportService extends CommerceBaseService {
  static const _base = 'api/v1/support/';
  final ApiClient _apiClient = ApiClient();

  // ── دامنه (اختیاری؛ بک‌اند از عضویت هم می‌تواند استخراج کند) ──
  // center>0 / region>0 → فیلتر/ایجاد همان دامنه؛
  // مقادیر ≤۰ فرستاده نمی‌شوند تا trusted_scope/listening_scope سرور تصمیم بگیرد.
  // تیکت توسعه‌دهنده سمت سرور همیشه center=-1,region=0 ست می‌شود.
  Map<String, dynamic> _scope([int? centerId, int? regionId]) => {
    if (centerId != null && centerId > 0) 'center_id': centerId,
    if (regionId != null && regionId > 0) 'region_id': regionId,
  };

  // ============================================================
  //  تیکت‌ها
  // ============================================================

  /// فهرست تیکت‌های قابل‌دسترس بازیگر (کارمند/متقاضی) + فیلترهای اختیاری.
  Future<Paged<TicketModel>> listTickets({
    int page = 1,
    int pageSize = 20,
    String? status,
    String? recipient,
    int? category,
    int? customer,
    String q = '',
    /// all | unread | pinned | archived | open | closed
    String inbox = 'all',
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (status != null && status.isNotEmpty) 'status': status,
          if (recipient != null && recipient.isNotEmpty) 'recipient': recipient,
          if (category != null) 'category': category,
          if (customer != null) 'customer': customer,
          if (q.isNotEmpty) 'q': q,
          if (inbox.isNotEmpty) 'inbox': inbox,
          ..._scope(centerId, regionId),
        },
      );
      return Paged.fromJson(r.data, TicketModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketModel> updateInboxPrefs(
    int ticketId, {
    bool? pinned,
    bool? archived,
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$ticketId/inbox-prefs/',
        data: {
          if (pinned != null) 'pinned': pinned,
          if (archived != null) 'archived': archived,
        },
      );
      final data = unwrap(r);
      if (data is! Map) {
        return TicketModel(id: ticketId);
      }
      return TicketModel(
        id: ticketId,
        isInboxPinned: data['is_inbox_pinned'] == true,
        isArchived: data['is_archived'] == true,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketModel> ticket(int id) async {
    try {
      final r = await dio.get('${_base}tickets/$id/');
      return TicketModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// تیکت‌های دارای پیام خوانده‌نشده از طرف مقابل — صندوق «پیام‌ها»ی
  /// صفحهٔ اعلان (برای متقاضی و کارمند؛ دامنهٔ دید سمت سرور است).
  Future<Paged<TicketModel>> unreadTickets({int page = 1, int pageSize = 50}) async {
    try {
      final r = await dio.get(
        '${_base}tickets/unread/',
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      return Paged.fromJson(r.data, TicketModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// واترمارک مطالعهٔ بازیگر فعلی — پس از باز کردن چت تیکت صدا زده می‌شود
  /// تا پیام‌ها از صندوق خوانده‌نشده‌ها خارج شوند.
  Future<void> markTicketRead(int id) async {
    try {
      await dio.post('${_base}tickets/$id/mark-read/');
    } catch (e) {
      fail(e);
    }
  }

  /// نقش‌های پروندهٔ همین متقاضی که قابل‌استفاده‌اند (واسط/مشاور).
  /// بک‌اند دقیقاً با همان منطقِ پذیرش create پاسخ می‌دهد؛ صفحه بر این
  /// اساس دکمه/گزینهٔ «گفتگو با واسط/مشاور» را فقط به صاحبش نشان می‌دهد.
  Future<Set<String>> caseRecipientOptions() async {
    try {
      final r = await dio.get('${_base}tickets/recipient-options/');
      final data = unwrap(r);
      if (data is! Map) return const {};
      return {
        if (data['mediator'] == true) TicketRecipients.mediator,
        if (data['counselor'] == true) TicketRecipients.counselor,
      };
    } catch (e) {
      fail(e);
    }
  }

  /// ایجاد تیکت. `customer` فقط برای کارمند معنا دارد (برای متقاضی از
  /// پروفایل خودش پر می‌شود). `description` به‌عنوان پیام اول ثبت می‌شود.
  Future<TicketModel> createTicket({
    required String subject,
    required String description,
    int? categoryId,
    int? customerId,
    String recipient = TicketRecipients.support,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/',
        data: {
          'subject': subject,
          'description': description,
          'recipient': recipient,
          if (categoryId != null) 'category': categoryId,
          if (customerId != null) 'customer': customerId,
          ..._scope(centerId, regionId),
        },
      );
      return TicketModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketModel> changeStatus(
    int id,
    String status, {
    String note = '',
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$id/status/',
        data: {'status': status, if (note.isNotEmpty) 'note': note},
      );
      return TicketModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketModel> close(int id) => _postTicket(id, 'close');

  Future<TicketModel> reopen(int id) => _postTicket(id, 'reopen');

  Future<TicketModel> _postTicket(int id, String action) async {
    try {
      final r = await dio.post('${_base}tickets/$id/$action/');
      return TicketModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ============================================================
  //  پیام‌ها (چت تیکت)
  // ============================================================

  Future<Paged<TicketMessageModel>> listMessages(
    int ticketId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/$ticketId/messages/',
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      return Paged.fromJson(r.data, TicketMessageModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// همگام‌سازی cursor-based + وضعیت زندهٔ طرف مقابل.
  Future<TicketSyncResult> syncMessages(
    int ticketId, {
    int? afterId,
    int? beforeId,
    int limit = 50,
    bool latest = false,
    bool markRead = true,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/$ticketId/sync/',
        queryParameters: {
          'limit': limit,
          if (afterId != null) 'after_id': afterId,
          if (beforeId != null) 'before_id': beforeId,
          if (latest) 'latest': 1,
          'mark_read': markRead ? 1 : 0,
        },
      );
      final data = unwrap(r);
      if (data is! Map) {
        return const TicketSyncResult();
      }
      final map = Map<String, dynamic>.from(data);
      final raw = map['messages'];
      final messages = <TicketMessageModel>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            messages.add(
              TicketMessageModel.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
      final ticket = map['ticket'];
      final pinnedRaw = map['pinned'];
      final pinned = <TicketMessageModel>[];
      if (pinnedRaw is List) {
        for (final item in pinnedRaw) {
          if (item is Map) {
            pinned.add(
              TicketMessageModel.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
      return TicketSyncResult(
        messages: messages,
        pinned: pinned,
        hasMore: map['has_more'] == true,
        state: TicketLiveState.fromJson(
          map['state'] is Map
              ? Map<String, dynamic>.from(map['state'] as Map)
              : null,
        ),
        ticketStatus: ticket is Map ? (ticket['status']?.toString() ?? '') : '',
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketLiveState> sendTyping(
    int ticketId, {
    bool active = true,
    String mode = 'text',
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$ticketId/typing/',
        data: {'active': active, 'mode': mode},
      );
      final data = unwrap(r);
      if (data is Map && data['state'] is Map) {
        return TicketLiveState.fromJson(
          Map<String, dynamic>.from(data['state'] as Map),
        );
      }
      return const TicketLiveState();
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketMessageModel> sendMessage(
    int ticketId,
    String body, {
    bool isInternal = false,
    int? replyToId,
    String? clientId,
  }) async {
    try {
      await _apiClient.ensureFreshAccessToken();
      final r = await dio.post(
        '${_base}tickets/$ticketId/messages/',
        data: {
          'body': body,
          'is_internal': isInternal,
          if (replyToId != null) 'reply_to': replyToId,
          if (clientId != null && clientId.isNotEmpty) 'client_id': clientId,
        },
      );
      final raw = unwrap(r);
      if (raw is! Map<String, dynamic>) {
        throw CommerceApiException(
          code: 'BAD_RESPONSE',
          message: 'پاسخ سرور برای ارسال پیام نامعتبر بود.',
        );
      }
      return TicketMessageModel.fromJson(raw);
    } catch (e) {
      fail(e);
    }
  }

  /// ارسال تصویر یا صوت (multipart مثل فایل‌های دوره).
  Future<TicketMessageModel> sendMediaMessage(
    int ticketId, {
    required MultipartFile file,
    required String mediaType,
    String body = '',
    int? replyToId,
    int? voiceDuration,
    bool isInternal = false,
    String? clientId,
  }) async {
    try {
      await _apiClient.ensureFreshAccessToken();
      final form = FormData.fromMap({
        'body': body,
        'media_type': mediaType,
        'is_internal': isInternal,
        'attachment': file,
        if (replyToId != null) 'reply_to': replyToId,
        if (voiceDuration != null) 'voice_duration': voiceDuration,
        if (clientId != null && clientId.isNotEmpty) 'client_id': clientId,
      });
      // Content-Type را دستی نگذار — اینترسپتور FormData با boundary ست می‌کند.
      final r = await dio.post(
        '${_base}tickets/$ticketId/messages/',
        data: form,
        options: Options(
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
      final raw = unwrap(r);
      if (raw is! Map<String, dynamic>) {
        throw CommerceApiException(
          code: 'BAD_RESPONSE',
          message: 'پاسخ سرور برای ارسال فایل نامعتبر بود.',
        );
      }
      return TicketMessageModel.fromJson(raw);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketMessageModel> updateMessage(
    int ticketId,
    int messageId,
    String body,
  ) async {
    try {
      final r = await dio.patch(
        '${_base}tickets/$ticketId/messages/$messageId/',
        data: {'body': body},
      );
      return TicketMessageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketMessageModel> deleteMessage(
    int ticketId,
    int messageId, {
    String scope = 'everyone',
  }) async {
    try {
      final r = await dio.delete(
        '${_base}tickets/$ticketId/messages/$messageId/',
        queryParameters: {'scope': scope},
      );
      final data = unwrap(r);
      if (data is Map<String, dynamic> && data['hidden'] == true) {
        return TicketMessageModel(id: messageId, isDeleted: true);
      }
      return TicketMessageModel.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketMessageModel> hideMessage(int ticketId, int messageId) async {
    try {
      await dio.post('${_base}tickets/$ticketId/messages/$messageId/hide/');
      return TicketMessageModel(id: messageId, isDeleted: true);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketMessageModel> pinMessage(
    int ticketId,
    int messageId, {
    bool pinned = true,
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$ticketId/messages/$messageId/pin/',
        data: {'pinned': pinned},
      );
      return TicketMessageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<List<TicketMessageModel>> listPinned(int ticketId) async {
    try {
      final r = await dio.get('${_base}tickets/$ticketId/pins/');
      final data = unwrap(r);
      if (data is! List) return const [];
      return [
        for (final item in data)
          if (item is Map)
            TicketMessageModel.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (e) {
      fail(e);
    }
  }

  Future<List<TicketMessageSearchHit>> searchMessages(
    int ticketId, {
    required String q,
    bool? mine,
    int limit = 30,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/$ticketId/search-messages/',
        queryParameters: {
          'q': q,
          'limit': limit,
          if (mine != null) 'mine': mine ? 1 : 0,
        },
      );
      final data = unwrap(r);
      if (data is! List) return const [];
      return [
        for (final item in data)
          if (item is Map)
            TicketMessageSearchHit.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (e) {
      fail(e);
    }
  }

  Future<List<TicketMessageModel>> forwardMessages(
    int ticketId, {
    required List<int> messageIds,
    required int targetTicketId,
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$ticketId/forward/',
        data: {
          'message_ids': messageIds,
          'target_ticket_id': targetTicketId,
        },
      );
      final data = unwrap(r);
      if (data is! Map) return const [];
      final raw = data['messages'];
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item is Map)
            TicketMessageModel.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (e) {
      fail(e);
    }
  }

  // ============================================================
  //  تخصیص مسئول
  // ============================================================

  Future<TicketAssignmentModel?> currentAssignee(int ticketId) async {
    try {
      final r = await dio.get('${_base}tickets/$ticketId/current-assignee/');
      final data = unwrap(r);
      if (data is Map<String, dynamic>) {
        return TicketAssignmentModel.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      // ۴۰۴/نبود مسئول → بدون خطای کاربری
      if (e.response?.statusCode == 404) return null;
      fail(e);
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<TicketAssignmentModel>> listAssignments(
    int ticketId, {
    int page = 1,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/$ticketId/assignments/',
        queryParameters: {'page': page},
      );
      return Paged.fromJson(r.data, TicketAssignmentModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// تخصیص/تغییر مسئول — سابقهٔ تخصیص قبلی در بک‌اند حفظ می‌شود.
  Future<Map<String, dynamic>> assign(
    int ticketId,
    int userId, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post(
        '${_base}tickets/$ticketId/assign/',
        data: {'assigned_to': userId, ..._scope(centerId, regionId)},
      );
      final data = unwrap(r);
      return data is Map<String, dynamic> ? data : const {};
    } catch (e) {
      fail(e);
    }
  }

  // ============================================================
  //  تاریخچهٔ وضعیت
  // ============================================================

  Future<Paged<TicketStatusHistoryModel>> listHistory(
    int ticketId, {
    int page = 1,
  }) async {
    try {
      final r = await dio.get(
        '${_base}tickets/$ticketId/history/',
        queryParameters: {'page': page},
      );
      return Paged.fromJson(r.data, TicketStatusHistoryModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  // ============================================================
  //  دسته‌بندی‌ها
  // ============================================================

  Future<Paged<TicketCategoryModel>> listCategories({
    int page = 1,
    int pageSize = 100,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}categories/',
        queryParameters: {'page': page, 'page_size': pageSize, ..._scope(centerId, regionId)},
      );
      return Paged.fromJson(r.data, TicketCategoryModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketCategoryModel> createCategory({
    required String name,
    required String code,
    String description = '',
    bool isActive = true,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final scope = _scope(centerId, regionId);
      final r = await dio.post(
        '${_base}categories/',
        queryParameters: scope,
        data: {
          'name': name,
          'code': code,
          if (description.isNotEmpty) 'description': description,
          'is_active': isActive,
          ...scope,
        },
      );
      return TicketCategoryModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<TicketCategoryModel> updateCategory(
    int id, {
    String? name,
    String? code,
    String? description,
    bool? isActive,
  }) async {
    try {
      final r = await dio.patch(
        '${_base}categories/$id/',
        data: {
          if (name != null) 'name': name,
          if (code != null) 'code': code,
          if (description != null) 'description': description,
          if (isActive != null) 'is_active': isActive,
        },
      );
      return TicketCategoryModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deactivateCategory(int id) async {
    try {
      await dio.post('${_base}categories/$id/deactivate/');
    } catch (e) {
      fail(e);
    }
  }
}
