import 'package:accounting/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAccountingRepository implements AccountingRepository {
  final List<JournalEntryData> entries = [
    JournalEntryData(
      id: 1,
      memo: 'pay',
      sourceType: 'billing_payment',
      sourceId: '9',
      issuedAt: '2026-11-30T10:00:00Z',
      lines: const [
        JournalLineData(id: 1, accountCode: 'CASH_WALLET', debit: '1000', credit: '0'),
        JournalLineData(id: 2, accountCode: 'SERVICE_REVENUE', debit: '0', credit: '1000'),
      ],
      centerId: 1,
      regionId: 1,
    ),
  ];

  @override
  Future<List<AccountData>> listAccounts({
    required int centerId,
    required int regionId,
  }) async =>
      [
        AccountData(
          id: 1,
          code: 'CASH_WALLET',
          name: 'نقد',
          accountType: 'cash_wallet',
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<List<JournalEntryData>> listEntries({
    required int centerId,
    required int regionId,
  }) async =>
      List<JournalEntryData>.from(entries);

  @override
  Future<List<TrialBalanceRow>> trialBalance({
    required int centerId,
    required int regionId,
  }) async =>
      const [
        TrialBalanceRow(
          accountCode: 'CASH_WALLET',
          accountName: 'نقد',
          debit: '1000',
          credit: '0',
          balance: '1000',
        ),
      ];

  @override
  Future<List<SettlementData>> listSettlements({
    required int centerId,
    required int regionId,
  }) async =>
      [
        SettlementData(
          id: 1,
          periodStart: '2026-11-01',
          periodEnd: '2026-11-30',
          partyType: 'provider',
          partyId: 7,
          amount: '400',
          status: 'draft',
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<SettlementData> createSettlement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      SettlementData(
        id: 2,
        periodStart: body['period_start']?.toString() ?? '',
        periodEnd: body['period_end']?.toString() ?? '',
        partyType: body['party_type']?.toString() ?? 'provider',
        partyId: (body['party_id'] as num?)?.toInt() ?? 0,
        amount: body['amount']?.toString() ?? '0',
        status: 'draft',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<SettlementData> issueSettlement(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      SettlementData(
        id: id,
        periodStart: '2026-11-01',
        periodEnd: '2026-11-30',
        partyType: 'provider',
        partyId: 7,
        amount: '400',
        status: 'issued',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<InvoiceData>> listInvoices({
    required int centerId,
    required int regionId,
  }) async =>
      [
        InvoiceData(
          id: 1,
          number: 'INV-1',
          partyType: 'center',
          partyId: centerId,
          amount: '500',
          status: 'draft',
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<InvoiceData> createInvoice({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      InvoiceData(
        id: 2,
        number: body['number']?.toString() ?? '',
        partyType: body['party_type']?.toString() ?? 'center',
        partyId: (body['party_id'] as num?)?.toInt() ?? 0,
        amount: '500',
        status: 'draft',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<InvoiceData> issueInvoice(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      InvoiceData(
        id: id,
        number: 'INV-1',
        partyType: 'center',
        partyId: centerId,
        amount: '500',
        status: 'issued',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<InvoiceData> voidInvoice(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      InvoiceData(
        id: id,
        number: 'INV-1',
        partyType: 'center',
        partyId: centerId,
        amount: '500',
        status: 'void',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<CounselorSettlementStatement> fetchSettlementStatement({
    required int centerId,
    required int regionId,
    required int providerId,
    required String periodStart,
    required String periodEnd,
    String deductions = '0',
  }) async =>
      CounselorSettlementStatement(
        providerId: providerId,
        providerName: 'Counselor',
        periodStart: periodStart,
        periodEnd: periodEnd,
        sessions: const [],
        totals: CounselorSettlementTotals(
          gross: '1000',
          counselorShareTotal: '500',
          centerShareTotal: '500',
          deductions: deductions,
          netPayable: '500',
          sessionCount: 0,
        ),
      );

  @override
  Future<PaymentLinkData> createPaymentLink({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      PaymentLinkData(
        trackingCode: 'ABC',
        paymentUrl: '/pay?ref=ABC',
        smsBody: 'pay',
        amount: body['amount']?.toString() ?? '0',
      );

  @override
  Future<List<TeachingFeeEntryData>> listTeachingFees({
    required int centerId,
    required int regionId,
    String? status,
    int? courseId,
  }) async =>
      const [];
}

void main() {
  test('fake list entries has two balanced lines', () async {
    final repo = _FakeAccountingRepository();
    final rows = await repo.listEntries(centerId: 1, regionId: 1);
    expect(rows.single.lines.length, 2);
    expect(rows.single.lines.first.debit, '1000');
    expect(rows.single.lines.last.credit, '1000');
  });

  test('fake issue settlement flips status', () async {
    final repo = _FakeAccountingRepository();
    final issued = await repo.issueSettlement(1, centerId: 1, regionId: 1);
    expect(issued.isIssued, isTrue);
  });

  test('fake void invoice', () async {
    final repo = _FakeAccountingRepository();
    final voided = await repo.voidInvoice(1, centerId: 1, regionId: 1);
    expect(voided.isVoid, isTrue);
  });
}
