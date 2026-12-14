import 'entities.dart';

abstract class BookingRepository {
  Future<List<SlotSearchResult>> searchSlots({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<BookingData> createHold({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  });

  Future<BookingData> confirmHold(
    int id, {
    required int centerId,
    required int regionId,
    String? idempotencyKey,
  });

  Future<List<BookingData>> listBookings({
    required int centerId,
    required int regionId,
    String? status,
  });

  Future<BookingData> getBooking(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<({BookingData booking, PenaltyInfo penalty})> cancelBooking(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
    String? idempotencyKey,
  });

  Future<({BookingData oldBooking, BookingData newBooking, PenaltyInfo penalty})>
      rescheduleBooking(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  });

  Future<({BookingData booking, PenaltyInfo penalty})> markNoShow(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
  });
}
