int? _int(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  final asInt = int.tryParse(s);
  if (asInt != null) return asInt;
  return num.tryParse(s)?.toInt();
}

num? _num(dynamic v) {
  if (v == null) return null;
  if (v is num) return v;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  return num.tryParse(s);
}

bool _bool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
  }
  return fallback;
}

String _str(dynamic v, [String fallback = '']) => v?.toString() ?? fallback;

List<int> _intList(dynamic raw) {
  if (raw is! List) return const [];
  final out = <int>[];
  for (final item in raw) {
    final n = _int(item);
    if (n != null) out.add(n);
  }
  return out;
}

List<String> _strList(dynamic raw) {
  if (raw is! List) return const [];
  return [for (final item in raw) item.toString()];
}

List<Map<String, dynamic>> _mapList(dynamic raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}

Map<String, dynamic> _map(dynamic raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const {};
}

class ClientPlanBenefitData {
  const ClientPlanBenefitData({
    this.id = 0,
    this.kind = 'session',
    this.title = '',
    this.serviceIds = const [],
    this.quantity,
    this.isUnlimited = false,
    this.period = 'whole_term',
    this.mode = 'both',
    this.sortOrder = 0,
  });

  final int id;
  final String kind;
  final String title;
  final List<int> serviceIds;
  final int? quantity;
  final bool isUnlimited;
  final String period;
  final String mode;
  final int sortOrder;

  factory ClientPlanBenefitData.fromJson(Map<String, dynamic> json) {
    return ClientPlanBenefitData(
      id: _int(json['id']) ?? 0,
      kind: _str(json['kind'], 'session'),
      title: _str(json['title']),
      serviceIds: _intList(json['service_ids']),
      quantity: _int(json['quantity']),
      isUnlimited: _bool(json['is_unlimited']),
      period: _str(json['period'], 'whole_term'),
      mode: _str(json['mode'], 'both'),
      sortOrder: _int(json['sort_order']) ?? 0,
    );
  }
}

class ClientPlanData {
  const ClientPlanData({
    this.id = 0,
    this.code = '',
    this.title = '',
    this.description = '',
    this.planType = 'individual',
    this.status = 'draft',
    this.basePrice = 0,
    this.salePrice,
    this.effectivePrice = 0,
    this.currency = 'IRT',
    this.currencyLabel = 'تومان',
    this.validityDays,
    this.cancelWindowHours = 24,
    this.noShowConsumes = true,
    this.freezeAllowed = false,
    this.freezeMaxTimes = 0,
    this.freezeMaxDays = 0,
    this.maxBeneficiaries = 1,
    this.visibility = 'public_app',
    this.corporateCode = '',
    this.sortOrder = 0,
    this.benefits = const [],
    this.subscriberCount = 0,
    this.centerId = -1,
    this.regionId = -1,
  });

  final int id;
  final String code;
  final String title;
  final String description;
  final String planType;
  final String status;
  final int basePrice;
  final int? salePrice;
  final int effectivePrice;
  final String currency;
  final String currencyLabel;
  final int? validityDays;
  final int cancelWindowHours;
  final bool noShowConsumes;
  final bool freezeAllowed;
  final int freezeMaxTimes;
  final int freezeMaxDays;
  final int maxBeneficiaries;
  final String visibility;
  final String corporateCode;
  final int sortOrder;
  final List<ClientPlanBenefitData> benefits;
  final int subscriberCount;
  final int centerId;
  final int regionId;

  bool get isActive => status == 'active';
  bool get isCorporate => planType == 'corporate';
  bool get isFamily => planType == 'family';

  factory ClientPlanData.fromJson(Map<String, dynamic> json) {
    final rawBenefits = json['benefits'];
    final benefits = rawBenefits is List
        ? rawBenefits
            .whereType<Map>()
            .map(
              (e) => ClientPlanBenefitData.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : const <ClientPlanBenefitData>[];
    final base = _int(json['base_price']) ?? 0;
    final sale = _int(json['sale_price']);
    final effective = _int(json['effective_price']) ?? sale ?? base;
    return ClientPlanData(
      id: _int(json['id']) ?? 0,
      code: _str(json['code']),
      title: _str(json['title']),
      description: _str(json['description']),
      planType: _str(json['plan_type'], 'individual'),
      status: _str(json['status'], 'draft'),
      basePrice: base,
      salePrice: sale,
      effectivePrice: effective,
      currency: _str(json['currency'], 'IRT'),
      currencyLabel: _str(json['currency_label'], 'تومان'),
      validityDays: _int(json['validity_days']),
      cancelWindowHours: _int(json['cancel_window_hours']) ?? 24,
      noShowConsumes: _bool(json['no_show_consumes'], true),
      freezeAllowed: _bool(json['freeze_allowed']),
      freezeMaxTimes: _int(json['freeze_max_times']) ?? 0,
      freezeMaxDays: _int(json['freeze_max_days']) ?? 0,
      maxBeneficiaries: _int(json['max_beneficiaries']) ?? 1,
      visibility: _str(json['visibility'], 'public_app'),
      corporateCode: _str(json['corporate_code']),
      sortOrder: _int(json['sort_order']) ?? 0,
      benefits: benefits,
      subscriberCount: _int(json['subscriber_count']) ?? 0,
      centerId: _int(json['center_id']) ?? -1,
      regionId: _int(json['region_id']) ?? -1,
    );
  }
}

class PlanPreviewData {
  const PlanPreviewData({
    this.summary = '',
    this.lines = const [],
    this.planId = 0,
    this.title = '',
    this.status = '',
    this.planType = '',
    this.effectivePrice = 0,
    this.currencyLabel = 'تومان',
  });

  final String summary;
  final List<String> lines;
  final int planId;
  final String title;
  final String status;
  final String planType;
  final int effectivePrice;
  final String currencyLabel;

  factory PlanPreviewData.fromJson(Map<String, dynamic> json) {
    final lines = _strList(json['lines']);
    final summary = _str(json['summary']);
    return PlanPreviewData(
      summary: summary.isNotEmpty ? summary : lines.join('\n'),
      lines: lines,
      planId: _int(json['plan_id']) ?? 0,
      title: _str(json['title']),
      status: _str(json['status']),
      planType: _str(json['plan_type']),
      effectivePrice: _int(json['effective_price']) ?? 0,
      currencyLabel: _str(json['currency_label'], 'تومان'),
    );
  }
}

class SubscriptionBeneficiaryData {
  const SubscriptionBeneficiaryData({
    this.id = 0,
    this.customerId = 0,
    this.isOwner = false,
    this.displayName = '',
  });

  final int id;
  final int customerId;
  final bool isOwner;
  final String displayName;

  factory SubscriptionBeneficiaryData.fromJson(Map<String, dynamic> json) {
    return SubscriptionBeneficiaryData(
      id: _int(json['id']) ?? 0,
      customerId: _int(json['customer_id']) ?? 0,
      isOwner: _bool(json['is_owner']),
      displayName: _str(json['display_name'] ?? json['full_name']),
    );
  }
}

class SubscriptionLedgerEntryData {
  const SubscriptionLedgerEntryData({
    this.id = 0,
    this.benefitKey = '',
    this.kind = '',
    this.delta = 0,
    this.bookingId,
    this.description = '',
    this.metadata = const {},
    this.createdAt = '',
  });

  final int id;
  final String benefitKey;
  final String kind;
  final int delta;
  final int? bookingId;
  final String description;
  final Map<String, dynamic> metadata;
  final String createdAt;

  factory SubscriptionLedgerEntryData.fromJson(Map<String, dynamic> json) {
    return SubscriptionLedgerEntryData(
      id: _int(json['id']) ?? 0,
      benefitKey: _str(json['benefit_key']),
      kind: _str(json['kind']),
      delta: _int(json['delta']) ?? 0,
      bookingId: _int(json['booking_id']),
      description: _str(json['description']),
      metadata: _map(json['metadata']),
      createdAt: _str(json['created_at']),
    );
  }
}

class ClientSubscriptionData {
  const ClientSubscriptionData({
    this.id = 0,
    this.planId = 0,
    this.planTitle = '',
    this.ownerCustomerId = 0,
    this.ownerDisplayName = '',
    this.status = '',
    this.periodStart = '',
    this.periodEnd = '',
    this.sponsorId,
    this.paidAmount = 0,
    this.freezeCount = 0,
    this.freezeDaysUsed = 0,
    this.frozenAt,
    this.freezeUntil,
    this.canceledAt,
    this.cancelReason = '',
    this.beneficiaries = const [],
    this.remainingBalances = const {},
    this.planSnapshot = const {},
    this.centerId = -1,
    this.regionId = -1,
    this.createdAt = '',
  });

  final int id;
  final int planId;
  final String planTitle;
  final int ownerCustomerId;
  final String ownerDisplayName;
  final String status;
  final String periodStart;
  final String periodEnd;
  final int? sponsorId;
  final int paidAmount;
  final int freezeCount;
  final int freezeDaysUsed;
  final String? frozenAt;
  final String? freezeUntil;
  final String? canceledAt;
  final String cancelReason;
  final List<SubscriptionBeneficiaryData> beneficiaries;
  final Map<String, int?> remainingBalances;
  final Map<String, dynamic> planSnapshot;
  final int centerId;
  final int regionId;
  final String createdAt;

  bool get isExpiringSoon {
    if (status != 'active' && status != 'trial') return false;
    final end = DateTime.tryParse(periodEnd);
    if (end == null) return false;
    final now = DateTime.now();
    return end.isAfter(now) && end.isBefore(now.add(const Duration(days: 7)));
  }

  bool get isLowRemaining {
    final limited = remainingBalances.values.whereType<int>();
    if (limited.isEmpty) return false;
    var lowest = limited.first;
    for (final v in limited) {
      if (v < lowest) lowest = v;
    }
    return lowest <= 2;
  }

  factory ClientSubscriptionData.fromJson(Map<String, dynamic> json) {
    final rawBenef = json['beneficiaries'];
    final beneficiaries = rawBenef is List
        ? rawBenef
            .whereType<Map>()
            .map(
              (e) => SubscriptionBeneficiaryData.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : const <SubscriptionBeneficiaryData>[];
    final balances = <String, int?>{};
    final rawBal = json['remaining_balances'];
    if (rawBal is Map) {
      rawBal.forEach((key, value) {
        balances[key.toString()] = value == null ? null : _int(value);
      });
    }
    final snap = json['plan_snapshot'];
    final title = _str(json['plan_title']).isNotEmpty
        ? _str(json['plan_title'])
        : (snap is Map ? _str(snap['title']) : '');
    return ClientSubscriptionData(
      id: _int(json['id']) ?? 0,
      planId: _int(json['plan_id'] ?? json['plan']) ?? 0,
      planTitle: title,
      ownerCustomerId: _int(json['owner_customer_id']) ?? 0,
      ownerDisplayName: _str(json['owner_display_name']),
      status: _str(json['status']),
      periodStart: _str(json['period_start']),
      periodEnd: _str(json['period_end']),
      sponsorId: _int(json['sponsor_id']),
      paidAmount: _int(json['paid_amount']) ?? 0,
      freezeCount: _int(json['freeze_count']) ?? 0,
      freezeDaysUsed: _int(json['freeze_days_used']) ?? 0,
      frozenAt: json['frozen_at']?.toString(),
      freezeUntil: json['freeze_until']?.toString(),
      canceledAt: json['canceled_at']?.toString(),
      cancelReason: _str(json['cancel_reason']),
      beneficiaries: beneficiaries,
      remainingBalances: balances,
      planSnapshot: snap is Map ? Map<String, dynamic>.from(snap) : const {},
      centerId: _int(json['center_id']) ?? -1,
      regionId: _int(json['region_id']) ?? -1,
      createdAt: _str(json['created_at']),
    );
  }
}

class CorporateContractData {
  const CorporateContractData({
    this.id = 0,
    this.organizationId = 0,
    this.code = '',
    this.title = '',
    this.coveredPlanIds = const [],
    this.budgetCap,
    this.budgetUsed = 0,
    this.seatCap,
    this.seatsUsed = 0,
    this.billingToOrg = true,
    this.startsAt = '',
    this.endsAt = '',
    this.isActive = true,
    this.centerId = -1,
    this.regionId = -1,
    this.createdAt = '',
  });

  final int id;
  final int organizationId;
  final String code;
  final String title;
  final List<int> coveredPlanIds;
  final int? budgetCap;
  final int budgetUsed;
  final int? seatCap;
  final int seatsUsed;
  final bool billingToOrg;
  final String startsAt;
  final String endsAt;
  final bool isActive;
  final int centerId;
  final int regionId;
  final String createdAt;

  factory CorporateContractData.fromJson(Map<String, dynamic> json) {
    return CorporateContractData(
      id: _int(json['id']) ?? 0,
      organizationId: _int(json['organization_id']) ?? 0,
      code: _str(json['code']),
      title: _str(json['title']),
      coveredPlanIds: _intList(json['covered_plan_ids']),
      budgetCap: _int(json['budget_cap']),
      budgetUsed: _int(json['budget_used']) ?? 0,
      seatCap: _int(json['seat_cap']),
      seatsUsed: _int(json['seats_used']) ?? 0,
      billingToOrg: _bool(json['billing_to_org'], true),
      startsAt: _str(json['starts_at']),
      endsAt: _str(json['ends_at']),
      isActive: _bool(json['is_active'], true),
      centerId: _int(json['center_id']) ?? -1,
      regionId: _int(json['region_id']) ?? -1,
      createdAt: _str(json['created_at']),
    );
  }
}

class ProrationPreviewData {
  const ProrationPreviewData({this.raw = const {}});

  final Map<String, dynamic> raw;

  int get amountDue => _int(raw['amount_due']) ?? 0;
  int get credit => _int(raw['credit']) ?? 0;
  int get unusedValue => _int(raw['unused_value']) ?? 0;
  int get targetPrice => _int(raw['target_price']) ?? 0;
  int get paidAmount => _int(raw['paid_amount']) ?? 0;
  bool get isUpgrade => raw['is_upgrade'] == true;

  factory ProrationPreviewData.fromJson(Map<String, dynamic> json) {
    return ProrationPreviewData(raw: Map<String, dynamic>.from(json));
  }
}

class RefundPreviewData {
  const RefundPreviewData({this.raw = const {}});

  final Map<String, dynamic> raw;

  int get refundAmount => _int(raw['refund_amount']) ?? 0;
  int get paidAmount => _int(raw['paid_amount']) ?? 0;
  int get cancelWindowHours => _int(raw['cancel_window_hours']) ?? 0;

  factory RefundPreviewData.fromJson(Map<String, dynamic> json) {
    return RefundPreviewData(raw: Map<String, dynamic>.from(json));
  }
}

class PlanChangeResult {
  const PlanChangeResult({
    required this.subscription,
    required this.proration,
  });

  final ClientSubscriptionData subscription;
  final ProrationPreviewData proration;
}

class CancelSubscriptionResult {
  const CancelSubscriptionResult({
    required this.subscription,
    required this.refund,
  });

  final ClientSubscriptionData subscription;
  final RefundPreviewData refund;
}

class SubscriptionReportKpis {
  const SubscriptionReportKpis({
    this.activeSubscribers = 0,
    this.newThisMonth = 0,
    this.newFirstTime = 0,
    this.renewals = 0,
    this.renewalRate = 0,
    this.churnCount = 0,
    this.churnRate = 0,
    this.revenueThisMonth = 0,
    this.unusedSessionUnits = 0,
    this.unusedSessionsLiability = 0,
  });

  final int activeSubscribers;
  final int newThisMonth;
  final int newFirstTime;
  final int renewals;
  final num renewalRate;
  final int churnCount;
  final num churnRate;
  final int revenueThisMonth;
  final int unusedSessionUnits;
  final int unusedSessionsLiability;

  factory SubscriptionReportKpis.fromJson(Map<String, dynamic> json) {
    return SubscriptionReportKpis(
      activeSubscribers: _int(json['active_subscribers']) ?? 0,
      newThisMonth: _int(json['new_this_month']) ?? 0,
      newFirstTime: _int(json['new_first_time']) ?? 0,
      renewals: _int(json['renewals']) ?? 0,
      renewalRate: _num(json['renewal_rate']) ?? 0,
      churnCount: _int(json['churn_count']) ?? 0,
      churnRate: _num(json['churn_rate']) ?? 0,
      revenueThisMonth: _int(json['revenue_this_month']) ?? 0,
      unusedSessionUnits: _int(json['unused_session_units']) ?? 0,
      unusedSessionsLiability: _int(json['unused_sessions_liability']) ?? 0,
    );
  }
}

class SubscriptionPlanSalesRow {
  const SubscriptionPlanSalesRow({
    this.planId = 0,
    this.planTitle = '',
    this.salesCount = 0,
    this.revenue = 0,
  });

  final int planId;
  final String planTitle;
  final int salesCount;
  final int revenue;

  factory SubscriptionPlanSalesRow.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanSalesRow(
      planId: _int(json['plan_id']) ?? 0,
      planTitle: _str(json['plan_title']),
      salesCount: _int(json['sales_count']) ?? 0,
      revenue: _int(json['revenue']) ?? 0,
    );
  }
}

class SubscriptionPlanUtilizationRow {
  const SubscriptionPlanUtilizationRow({
    this.planId = 0,
    this.planTitle = '',
    this.granted = 0,
    this.consumed = 0,
    this.utilizationPct = 0,
  });

  final int planId;
  final String planTitle;
  final int granted;
  final int consumed;
  final num utilizationPct;

  factory SubscriptionPlanUtilizationRow.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanUtilizationRow(
      planId: _int(json['plan_id']) ?? 0,
      planTitle: _str(json['plan_title']),
      granted: _int(json['granted']) ?? 0,
      consumed: _int(json['consumed']) ?? 0,
      utilizationPct: _num(json['utilization_pct']) ?? 0,
    );
  }
}

class SubscriptionExpiringDayRow {
  const SubscriptionExpiringDayRow({
    this.date = '',
    this.count = 0,
    this.planTitles = const [],
  });

  final String date;
  final int count;
  final List<String> planTitles;

  factory SubscriptionExpiringDayRow.fromJson(Map<String, dynamic> json) {
    return SubscriptionExpiringDayRow(
      date: _str(json['date']),
      count: _int(json['count']) ?? 0,
      planTitles: _strList(json['plan_titles']),
    );
  }
}

class SubscriptionReportData {
  const SubscriptionReportData({
    this.dateFrom = '',
    this.dateTo = '',
    this.branchId,
    this.kpis = const SubscriptionReportKpis(),
    this.salesByPlan = const [],
    this.utilizationByPlan = const [],
    this.expiringNext30Days = const [],
  });

  final String dateFrom;
  final String dateTo;
  final int? branchId;
  final SubscriptionReportKpis kpis;
  final List<SubscriptionPlanSalesRow> salesByPlan;
  final List<SubscriptionPlanUtilizationRow> utilizationByPlan;
  final List<SubscriptionExpiringDayRow> expiringNext30Days;

  factory SubscriptionReportData.fromJson(Map<String, dynamic> json) {
    final filters = _map(json['filters']);
    final kpisRaw = _map(json['kpis']);
    return SubscriptionReportData(
      dateFrom: _str(filters['date_from']),
      dateTo: _str(filters['date_to']),
      branchId: _int(filters['branch_id']),
      kpis: SubscriptionReportKpis.fromJson(kpisRaw),
      salesByPlan: [
        for (final item in _mapList(json['sales_by_plan']))
          SubscriptionPlanSalesRow.fromJson(item),
      ],
      utilizationByPlan: [
        for (final item in _mapList(json['utilization_by_plan']))
          SubscriptionPlanUtilizationRow.fromJson(item),
      ],
      expiringNext30Days: [
        for (final item in _mapList(json['expiring_next_30_days']))
          SubscriptionExpiringDayRow.fromJson(item),
      ],
    );
  }
}
