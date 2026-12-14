import "entities.dart";

abstract class SupportCenterRepository {
  Future<List<TenantTicket>> listTickets({
    required int centerId,
    required int regionId,
    String? queue,
    String? status,
  });

  Future<TenantTicket> getTicket({
    required int centerId,
    required int regionId,
    required int ticketId,
  });

  Future<TenantTicket> createTicket({
    required int centerId,
    required int regionId,
    required String subject,
    String description = "",
    String queue = "general",
    String category = "",
    int? customerId,
    int? assigneeId,
  });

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
  });

  Future<List<TenantTicketMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int ticketId,
  });

  Future<TenantTicketMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int ticketId,
    required String body,
    bool isInternal = false,
  });
}
