class TenantTicket {
  const TenantTicket({
    required this.id,
    required this.centerId,
    required this.regionId,
    required this.subject,
    required this.description,
    required this.queue,
    required this.status,
    this.category = "",
    this.customerId,
    this.assigneeId,
    this.createdById,
    this.createdAt,
    this.updatedAt,
    this.closedAt,
  });

  final int id;
  final int centerId;
  final int regionId;
  final String subject;
  final String description;
  final String queue;
  final String status;
  final String category;
  final int? customerId;
  final int? assigneeId;
  final int? createdById;
  final String? createdAt;
  final String? updatedAt;
  final String? closedAt;

  factory TenantTicket.fromJson(Map<String, dynamic> json) => TenantTicket(
        id: (json["id"] as num).toInt(),
        centerId: (json["center_id"] as num?)?.toInt() ?? 0,
        regionId: (json["region_id"] as num?)?.toInt() ?? 0,
        subject: (json["subject"] ?? "").toString(),
        description: (json["description"] ?? "").toString(),
        queue: (json["queue"] ?? "general").toString(),
        status: (json["status"] ?? "open").toString(),
        category: (json["category"] ?? "").toString(),
        customerId: (json["customer_id"] as num?)?.toInt(),
        assigneeId: (json["assignee_id"] as num?)?.toInt(),
        createdById: (json["created_by_id"] as num?)?.toInt(),
        createdAt: json["created_at"]?.toString(),
        updatedAt: json["updated_at"]?.toString(),
        closedAt: json["closed_at"]?.toString(),
      );
}

class TenantTicketMessage {
  const TenantTicketMessage({
    required this.id,
    required this.ticketId,
    required this.body,
    this.isInternal = false,
    this.senderUserId,
    this.senderCustomerId,
    this.createdAt,
  });

  final int id;
  final int ticketId;
  final String body;
  final bool isInternal;
  final int? senderUserId;
  final int? senderCustomerId;
  final String? createdAt;

  factory TenantTicketMessage.fromJson(Map<String, dynamic> json) =>
      TenantTicketMessage(
        id: (json["id"] as num).toInt(),
        ticketId: (json["ticket_id"] as num).toInt(),
        body: (json["body"] ?? "").toString(),
        isInternal: json["is_internal"] == true,
        senderUserId: (json["sender_user_id"] as num?)?.toInt(),
        senderCustomerId: (json["sender_customer_id"] as num?)?.toInt(),
        createdAt: json["created_at"]?.toString(),
      );
}
