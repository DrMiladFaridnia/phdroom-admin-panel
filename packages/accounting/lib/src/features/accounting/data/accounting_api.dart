import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class AccountingApiRepository implements AccountingRepository {
  AccountingApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<AccountData>> listAccounts({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/accounts/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => AccountData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<JournalEntryData>> listEntries({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/entries/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => JournalEntryData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<TrialBalanceRow>> trialBalance({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/trial-balance/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => TrialBalanceRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<SettlementData>> listSettlements({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/settlements/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => SettlementData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<SettlementData> createSettlement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/settlements/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SettlementData.fromJson(_item(res));
  }

  @override
  Future<SettlementData> issueSettlement(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/settlements/$id/issue/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return SettlementData.fromJson(_item(res));
  }

  @override
  Future<List<InvoiceData>> listInvoices({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/invoices/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => InvoiceData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<InvoiceData> createInvoice({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/invoices/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return InvoiceData.fromJson(_item(res));
  }

  @override
  Future<InvoiceData> issueInvoice(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/invoices/$id/issue/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return InvoiceData.fromJson(_item(res));
  }

  @override
  Future<InvoiceData> voidInvoice(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/invoices/$id/void/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return InvoiceData.fromJson(_item(res));
  }

  @override
  Future<CounselorSettlementStatement> fetchSettlementStatement({
    required int centerId,
    required int regionId,
    required int providerId,
    required String periodStart,
    required String periodEnd,
    String deductions = '0',
  }) async {
    final res = await _dio.get(
      '/api/v1/accounting/settlements/statement/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'provider_id': providerId,
        'period_start': periodStart,
        'period_end': periodEnd,
        'deductions': deductions,
      },
    );
    return CounselorSettlementStatement.fromJson(_item(res));
  }

  @override
  Future<PaymentLinkData> createPaymentLink({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/accounting/payment-links/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PaymentLinkData.fromJson(_item(res));
  }

  @override
  Future<List<TeachingFeeEntryData>> listTeachingFees({
    required int centerId,
    required int regionId,
    String? status,
    int? courseId,
  }) async {
    final q = _scope(centerId, regionId);
    if (status != null && status.isNotEmpty) q['status'] = status;
    if (courseId != null) q['course_id'] = courseId;
    final res = await _dio.get(
      '/api/v1/accounting/teaching-fees/',
      queryParameters: q,
    );
    final raw = res.data;
    final list = raw is Map && raw['data'] is Map && raw['data']['results'] is List
        ? raw['data']['results'] as List
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list
        .whereType<Map>()
        .map((e) => TeachingFeeEntryData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
