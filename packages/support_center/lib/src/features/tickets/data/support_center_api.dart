import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class SupportCenterApiRepository implements SupportCenterRepository {
  SupportCenterApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/support/center/tickets/";

  Map<String, dynamic> _scope(
    int centerId,
    int regionId, [
    Map<String, dynamic>? extra,
  ]) =>
      {
        "center_id": centerId,
        "region_id": regionId,
        if (extra != null) ...extra,
      };

  dynamic _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic> && raw.containsKey("data")) {
      return raw["data"];
    }
    if (raw is Map && raw.containsKey("data")) {
      return raw["data"];
    }
    return raw;
  }

  @override
  Future<List<TenantTicket>> listTickets({
    required int centerId,
    required int regionId,
    String? queue,
    String? status,
  }) async {
    final extra = <String, dynamic>{};
    if (queue != null && queue.isNotEmpty) extra["queue"] = queue;
    if (status != null && status.isNotEmpty) extra["status"] = status;
    final res = await _dio.get<dynamic>(
      _base,
      queryParameters: _scope(centerId, regionId, extra.isEmpty ? null : extra),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map((e) => TenantTicket.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<TenantTicket> getTicket({
    required int centerId,
    required int regionId,
    required int ticketId,
  }) async {
    final res = await _dio.get<dynamic>(
      "$_base$ticketId/",
      queryParameters: _scope(centerId, regionId),
    );
    return TenantTicket.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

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
    final res = await _dio.post<dynamic>(
      _base,
      queryParameters: _scope(centerId, regionId),
      data: {
        "subject": subject,
        "description": description,
        "queue": queue,
        "category": category,
        if (customerId != null) "customer_id": customerId,
        if (assigneeId != null) "assignee_id": assigneeId,
      },
    );
    return TenantTicket.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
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
    final body = <String, dynamic>{};
    if (subject != null) body["subject"] = subject;
    if (description != null) body["description"] = description;
    if (queue != null) body["queue"] = queue;
    if (category != null) body["category"] = category;
    if (status != null) body["status"] = status;
    if (assigneeId != null) body["assignee_id"] = assigneeId;
    final res = await _dio.patch<dynamic>(
      "$_base$ticketId/",
      queryParameters: _scope(centerId, regionId),
      data: body,
    );
    return TenantTicket.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<List<TenantTicketMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int ticketId,
  }) async {
    final res = await _dio.get<dynamic>(
      "$_base$ticketId/messages/",
      queryParameters: _scope(centerId, regionId),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map(
          (e) =>
              TenantTicketMessage.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<TenantTicketMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int ticketId,
    required String body,
    bool isInternal = false,
  }) async {
    final res = await _dio.post<dynamic>(
      "$_base$ticketId/messages/",
      queryParameters: _scope(centerId, regionId),
      data: {
        "body": body,
        "is_internal": isInternal,
      },
    );
    return TenantTicketMessage.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }
}
