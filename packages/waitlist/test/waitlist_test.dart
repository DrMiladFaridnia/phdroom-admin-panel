import 'package:flutter_test/flutter_test.dart';
import 'package:waitlist/waitlist.dart';

class _FakeWaitlistRepository implements WaitlistRepository {
  final List<WaitlistEntryData> _rows = [
    const WaitlistEntryData(
      id: 1,
      clientId: 10,
      serviceId: 2,
      providerId: null,
      preferredStart: '2026-12-01T08:00:00Z',
      preferredEnd: '2026-12-01T18:00:00Z',
      priority: 0,
      status: 'waiting',
      centerId: 1,
      regionId: 1,
    ),
  ];

  @override
  Future<WaitlistAcceptResult> acceptOffer(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final entry = WaitlistEntryData(
      id: id,
      clientId: 10,
      serviceId: 2,
      preferredStart: '2026-12-01T08:00:00Z',
      preferredEnd: '2026-12-01T18:00:00Z',
      priority: 0,
      status: 'booked',
      bookingId: 99,
      centerId: centerId,
      regionId: regionId,
    );
    return WaitlistAcceptResult(
      entry: entry,
      bookingId: 99,
      bookingCode: 'BTEST',
      bookingStatus: 'held',
    );
  }

  @override
  Future<WaitlistEntryData> join({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final entry = WaitlistEntryData(
      id: 2,
      clientId: (body['client_id'] as num?)?.toInt() ?? 11,
      serviceId: (body['service_id'] as num?)?.toInt() ?? 2,
      preferredStart: body['preferred_start']?.toString() ?? '',
      preferredEnd: body['preferred_end']?.toString() ?? '',
      priority: (body['priority'] as num?)?.toInt() ?? 0,
      status: 'waiting',
      centerId: centerId,
      regionId: regionId,
    );
    _rows.add(entry);
    return entry;
  }

  @override
  Future<WaitlistEntryData> leave(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return WaitlistEntryData(
      id: id,
      clientId: 10,
      serviceId: 2,
      preferredStart: '2026-12-01T08:00:00Z',
      preferredEnd: '2026-12-01T18:00:00Z',
      priority: 0,
      status: 'cancelled',
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<List<WaitlistEntryData>> listEntries({
    required int centerId,
    required int regionId,
    String? status,
    int? serviceId,
  }) async {
    return List<WaitlistEntryData>.from(_rows);
  }

  @override
  Future<WaitlistEntryData> updateFollowUpNote(
    int id, {
    required int centerId,
    required int regionId,
    required String note,
  }) async {
    return WaitlistEntryData(
      id: id,
      clientId: 10,
      serviceId: 2,
      preferredStart: '2026-12-01T08:00:00Z',
      preferredEnd: '2026-12-01T18:00:00Z',
      priority: 0,
      status: 'waiting',
      followUpNote: note,
      centerId: centerId,
      regionId: regionId,
    );
  }
}

void main() {
  test('fake list returns waiting entry', () async {
    final repo = _FakeWaitlistRepository();
    final rows = await repo.listEntries(centerId: 1, regionId: 1);
    expect(rows.single.status, 'waiting');
  });

  test('fake join then leave', () async {
    final repo = _FakeWaitlistRepository();
    final joined = await repo.join(
      centerId: 1,
      regionId: 1,
      body: const {
        'client_id': 11,
        'service_id': 2,
        'preferred_start': '2026-12-01T08:00:00Z',
        'preferred_end': '2026-12-01T18:00:00Z',
      },
    );
    expect(joined.isWaiting, isTrue);
    final left = await repo.leave(joined.id, centerId: 1, regionId: 1);
    expect(left.status, 'cancelled');
  });

  test('fake accept offer returns booking', () async {
    final repo = _FakeWaitlistRepository();
    final result = await repo.acceptOffer(1, centerId: 1, regionId: 1);
    expect(result.bookingId, 99);
    expect(result.entry.isBooked, isTrue);
  });
}
