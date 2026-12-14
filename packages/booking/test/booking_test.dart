import 'package:flutter_test/flutter_test.dart';
import 'package:booking/booking.dart';

class _FakeBookingRepository implements BookingRepository {
  @override
  Future<({BookingData booking, PenaltyInfo penalty})> cancelBooking(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    return (
      booking: BookingData(
        id: id,
        code: 'B1',
        serviceId: 1,
        providerId: 2,
        resourceId: null,
        clientId: 3,
        startAt: '2026-12-01T09:00:00Z',
        endAt: '2026-12-01T10:00:00Z',
        status: 'cancelled',
        holdExpiresAt: null,
        policySnapshot: const {},
        parentBooking: null,
        groupCode: '',
        sessionIndex: 1,
        sessionCount: 1,
      ),
      penalty: const PenaltyInfo(penaltyAmount: 0, currency: 'IRT'),
    );
  }

  @override
  Future<BookingData> confirmHold(
    int id, {
    required int centerId,
    required int regionId,
    String? idempotencyKey,
  }) async {
    return BookingData(
      id: id,
      code: 'B1',
      serviceId: 1,
      providerId: 2,
      resourceId: null,
      clientId: 3,
      startAt: '2026-12-01T09:00:00Z',
      endAt: '2026-12-01T10:00:00Z',
      status: 'confirmed',
      holdExpiresAt: null,
      policySnapshot: const {},
      parentBooking: null,
      groupCode: '',
      sessionIndex: 1,
      sessionCount: 1,
    );
  }

  @override
  Future<BookingData> createHold({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) async {
    return const BookingData(
      id: 1,
      code: 'B1',
      serviceId: 1,
      providerId: 2,
      resourceId: null,
      clientId: 3,
      startAt: '2026-12-01T09:00:00Z',
      endAt: '2026-12-01T10:00:00Z',
      status: 'held',
      holdExpiresAt: '2026-12-01T08:15:00Z',
      policySnapshot: {},
      parentBooking: null,
      groupCode: '',
      sessionIndex: 1,
      sessionCount: 1,
    );
  }

  @override
  Future<BookingData> getBooking(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return createHold(centerId: centerId, regionId: regionId, body: const {});
  }

  @override
  Future<List<BookingData>> listBookings({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    return [
      await createHold(centerId: centerId, regionId: regionId, body: const {}),
    ];
  }

  @override
  Future<({BookingData booking, PenaltyInfo penalty})> markNoShow(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
  }) async {
    return cancelBooking(id, centerId: centerId, regionId: regionId);
  }

  @override
  Future<({BookingData oldBooking, BookingData newBooking, PenaltyInfo penalty})>
      rescheduleBooking(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) async {
    final old = await createHold(
      centerId: centerId,
      regionId: regionId,
      body: const {},
    );
    final neu = await confirmHold(id, centerId: centerId, regionId: regionId);
    return (
      oldBooking: old,
      newBooking: neu,
      penalty: const PenaltyInfo(penaltyAmount: 0, currency: 'IRT'),
    );
  }

  @override
  Future<List<SlotSearchResult>> searchSlots({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    return const [
      SlotSearchResult(
        serviceId: 1,
        providerId: 2,
        resourceId: null,
        start: '2026-12-01T09:00:00Z',
        end: '2026-12-01T10:00:00Z',
        durationMinutes: 60,
      ),
    ];
  }
}

void main() {
  test('fake repository search returns slot', () async {
    final repo = _FakeBookingRepository();
    final slots = await repo.searchSlots(
      centerId: 1,
      regionId: 1,
      body: const {'service_id': 1},
    );
    expect(slots.single.providerId, 2);
  });

  test('fake hold then cancel', () async {
    final repo = _FakeBookingRepository();
    final hold = await repo.createHold(
      centerId: 1,
      regionId: 1,
      body: const {'service_id': 1, 'provider_id': 2, 'client_id': 3},
    );
    expect(hold.status, 'held');
    final cancelled = await repo.cancelBooking(hold.id, centerId: 1, regionId: 1);
    expect(cancelled.booking.status, 'cancelled');
  });
}
