import 'package:flutter_test/flutter_test.dart';
import 'package:referrals/referrals.dart';

class _FakeReferralsRepository implements ReferralsRepository {
  final List<ReferralData> _rows = [
    const ReferralData(
      id: 1,
      caseId: 10,
      toProviderId: 2,
      status: 'draft',
      payload: {'specialty_needed': 'psychiatry'},
      centerId: 1,
      regionId: 1,
    ),
  ];

  @override
  Future<ReferralData> accept(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return ReferralData(
      id: id,
      caseId: 10,
      status: 'accepted',
      payload: const {},
      grantId: 55,
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<ReferralData> create({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final row = ReferralData(
      id: 2,
      caseId: (body['case_id'] as num?)?.toInt() ?? 0,
      toProviderId: (body['to_provider_id'] as num?)?.toInt(),
      toCenterId: (body['to_center_id'] as num?)?.toInt(),
      status: 'draft',
      payload: body['payload'] is Map
          ? Map<String, dynamic>.from(body['payload'] as Map)
          : <String, dynamic>{},
      attachmentIds: body['attachment_ids'] is List
          ? [
              for (final e in body['attachment_ids'] as List)
                if (e is num) e.toInt(),
            ]
          : const [],
      centerId: centerId,
      regionId: regionId,
    );
    _rows.add(row);
    return row;
  }

  @override
  Future<List<ReferralData>> list({
    required int centerId,
    required int regionId,
    String? status,
    bool inbox = false,
    int? caseId,
  }) async {
    var rows = List<ReferralData>.from(_rows);
    if (caseId != null) {
      rows = rows.where((r) => r.caseId == caseId).toList();
    }
    return rows;
  }

  @override
  Future<ReferralData> reject(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return ReferralData(
      id: id,
      caseId: 10,
      status: 'rejected',
      payload: const {},
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<ReferralData> send(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    return ReferralData(
      id: id,
      caseId: 10,
      status: 'sent',
      payload: const {'specialty_needed': 'psychiatry'},
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<ReferralData> recordOutcome(
    int id, {
    required int centerId,
    required int regionId,
    required String outcomeSummary,
  }) async {
    return ReferralData(
      id: id,
      caseId: 10,
      status: 'completed',
      payload: const {},
      outcomeSummary: outcomeSummary,
      outcomeAt: '2026-05-01T10:00:00Z',
      centerId: centerId,
      regionId: regionId,
    );
  }
}

void main() {
  test('fake list returns draft', () async {
    final repo = _FakeReferralsRepository();
    final rows = await repo.list(centerId: 1, regionId: 1);
    expect(rows.single.isDraft, isTrue);
  });

  test('fake create then send', () async {
    final repo = _FakeReferralsRepository();
    final created = await repo.create(
      centerId: 1,
      regionId: 1,
      body: const {
        'case_id': 11,
        'to_provider_id': 3,
        'attachment_ids': [7, 8],
        'payload': {
          'urgency': 'high',
          'destination_type': 'counselor',
          'reason_summary': 'consult',
        },
      },
    );
    expect(created.isDraft, isTrue);
    expect(created.attachmentIds, [7, 8]);
    expect(created.payload['urgency'], 'high');
    final sent = await repo.send(created.id, centerId: 1, regionId: 1);
    expect(sent.isSent, isTrue);
  });

  test('fake accept sets grant', () async {
    final repo = _FakeReferralsRepository();
    final accepted = await repo.accept(1, centerId: 1, regionId: 1);
    expect(accepted.isAccepted, isTrue);
    expect(accepted.grantId, 55);
  });

  test('fake record outcome completes referral', () async {
    final repo = _FakeReferralsRepository();
    final done = await repo.recordOutcome(
      1,
      centerId: 1,
      regionId: 1,
      outcomeSummary: 'مراجع به روان‌پزشک ارجاع شد',
    );
    expect(done.isCompleted, isTrue);
    expect(done.outcomeSummary, contains('روان‌پزشک'));
  });

  test('entity parses destination and urgency helpers', () {
    final row = ReferralData.fromJson({
      'id': 3,
      'case_id': 9,
      'status': 'sent',
      'to_center_id': 1,
      'payload': {
        'destination_type': 'center',
        'urgency': 'high',
        'reason_summary': 'نیاز به مرکز تخصصی',
      },
      'attachment_ids': [1],
      'center_id': 1,
      'region_id': 1,
      'to_center_label': 'مرکز الف',
    });
    expect(row.resolvedDestinationType, 'center');
    expect(row.displayUrgency, 'فوری');
    expect(row.displayDestination, 'مرکز الف');
    expect(row.attachmentIds, [1]);
  });
}
