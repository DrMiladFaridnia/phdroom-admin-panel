import 'entities.dart';

abstract class AccountingRepository {
  Future<List<AccountData>> listAccounts({
    required int centerId,
    required int regionId,
  });

  Future<List<JournalEntryData>> listEntries({
    required int centerId,
    required int regionId,
  });

  Future<List<TrialBalanceRow>> trialBalance({
    required int centerId,
    required int regionId,
  });

  Future<List<SettlementData>> listSettlements({
    required int centerId,
    required int regionId,
  });

  Future<SettlementData> createSettlement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<SettlementData> issueSettlement(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<InvoiceData>> listInvoices({
    required int centerId,
    required int regionId,
  });

  Future<InvoiceData> createInvoice({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<InvoiceData> issueInvoice(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<InvoiceData> voidInvoice(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<CounselorSettlementStatement> fetchSettlementStatement({
    required int centerId,
    required int regionId,
    required int providerId,
    required String periodStart,
    required String periodEnd,
    String deductions = '0',
  });

  Future<PaymentLinkData> createPaymentLink({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  /// GW3-05 · F-04
  Future<List<TeachingFeeEntryData>> listTeachingFees({
    required int centerId,
    required int regionId,
    String? status,
    int? courseId,
  });
}
