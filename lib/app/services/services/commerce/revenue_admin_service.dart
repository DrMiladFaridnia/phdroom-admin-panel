// سرویس فهرست یکپارچه درآمد — سفارش، پرداخت و تراکنش کیف پول.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class RevenueSummary {
  const RevenueSummary({
    this.orders = 0,
    this.payments = 0,
    this.wallets = 0,
    this.successfulPaymentAmount = 0,
  });

  final int orders;
  final int payments;
  final int wallets;
  final int successfulPaymentAmount;

  factory RevenueSummary.fromJson(dynamic raw) {
    final map = raw is Map ? raw : const {};
    int n(dynamic v) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;
    return RevenueSummary(
      orders: n(map['orders']),
      payments: n(map['payments']),
      wallets: n(map['wallets']),
      successfulPaymentAmount: n(map['successful_payment_amount']),
    );
  }
}

class RevenueRow {
  const RevenueRow({
    required this.source,
    required this.sourceLabel,
    required this.sourceId,
    required this.kind,
    required this.kindLabel,
    required this.title,
    required this.amount,
    required this.direction,
    required this.status,
    required this.statusLabel,
    required this.reference,
    required this.personName,
    required this.personPhone,
    required this.personNationalId,
    required this.personCode,
    this.createdAt,
  });

  final String source;
  final String sourceLabel;
  final int sourceId;
  final String kind;
  final String kindLabel;
  final String title;
  final int amount;
  final String direction;
  final String status;
  final String statusLabel;
  final String reference;
  final String personName;
  final String personPhone;
  final String personNationalId;
  final String personCode;
  final DateTime? createdAt;

  int get signedAmount => direction == 'out' ? -amount : amount;

  factory RevenueRow.fromJson(Map<String, dynamic> j) {
    int n(dynamic v) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;
    String s(dynamic v) => v?.toString() ?? '';
    return RevenueRow(
      source: s(j['source']),
      sourceLabel: s(j['source_label']),
      sourceId: n(j['source_id']),
      kind: s(j['kind']),
      kindLabel: s(j['kind_label']),
      title: s(j['title']),
      amount: n(j['amount']),
      direction: s(j['direction']),
      status: s(j['status']),
      statusLabel: s(j['status_label']),
      reference: s(j['reference']),
      personName: s(j['person_name']),
      personPhone: s(j['person_phone']),
      personNationalId: s(j['person_national_id']),
      personCode: s(j['person_code']),
      createdAt: DateTime.tryParse(s(j['created_at'])),
    );
  }
}

class RevenuePage {
  const RevenuePage({required this.rows, required this.summary});

  final Paged<RevenueRow> rows;
  final RevenueSummary summary;
}

class RevenueAdminService extends CommerceBaseService {
  Future<RevenuePage> list({
    int page = 1,
    String? q,
    String? kind,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      final r = await dio.get('api/v1/revenue/admin/', queryParameters: {
        'page': page,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (kind != null && kind.isNotEmpty && kind != 'all') 'kind': kind,
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      });
      // ResponseInterceptor قبلاً envelope را باز کرده؛ r.data همان
      // {results, count, summary, ...} است. هر ردیف را صریح به
      // Map<String,dynamic> می‌ریزیم تا whereType در Paged ردیف‌ها را
      // (به‌خصوص روی وب) خالی نکند.
      final payload = _asMap(r.data);
      final rows = <RevenueRow>[];
      final rawRows = payload['results'];
      if (rawRows is List) {
        for (final item in rawRows) {
          final map = _asMapOrNull(item);
          if (map != null) rows.add(RevenueRow.fromJson(map));
        }
      }
      return RevenuePage(
        rows: Paged<RevenueRow>(
          results: rows,
          count: _asInt(payload['count'], rows.length),
          totalPages: _asInt(payload['total_pages'], 1),
          currentPage: _asInt(payload['current_page'], page),
          hasNext: payload['has_next'] == true,
          hasPrevious: payload['has_previous'] == true,
        ),
        summary: RevenueSummary.fromJson(payload['summary']),
      );
    } catch (e) {
      fail(e);
    }
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  static Map<String, dynamic>? _asMapOrNull(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  static int _asInt(dynamic v, int fallback) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? fallback;
  }
}
