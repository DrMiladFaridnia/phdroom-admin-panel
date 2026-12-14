class AccountData {
  const AccountData({
    required this.id,
    required this.code,
    required this.name,
    required this.accountType,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String code;
  final String name;
  final String accountType;
  final int centerId;
  final int regionId;

  factory AccountData.fromJson(Map<String, dynamic> json) {
    return AccountData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      accountType: json['account_type']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class JournalLineData {
  const JournalLineData({
    required this.id,
    required this.accountCode,
    required this.debit,
    required this.credit,
    this.description = '',
  });

  final int id;
  final String accountCode;
  final String debit;
  final String credit;
  final String description;

  factory JournalLineData.fromJson(Map<String, dynamic> json) {
    return JournalLineData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      accountCode: json['account_code']?.toString() ?? '',
      debit: json['debit']?.toString() ?? '0',
      credit: json['credit']?.toString() ?? '0',
      description: json['description']?.toString() ?? '',
    );
  }
}

class JournalEntryData {
  const JournalEntryData({
    required this.id,
    required this.memo,
    required this.sourceType,
    required this.sourceId,
    required this.issuedAt,
    required this.lines,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String memo;
  final String sourceType;
  final String sourceId;
  final String issuedAt;
  final List<JournalLineData> lines;
  final int centerId;
  final int regionId;

  factory JournalEntryData.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    final lines = rawLines is List
        ? rawLines
            .whereType<Map>()
            .map((e) => JournalLineData.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <JournalLineData>[];
    return JournalEntryData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      memo: json['memo']?.toString() ?? '',
      sourceType: json['source_type']?.toString() ?? '',
      sourceId: json['source_id']?.toString() ?? '',
      issuedAt: json['issued_at']?.toString() ?? '',
      lines: lines,
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class TrialBalanceRow {
  const TrialBalanceRow({
    required this.accountCode,
    required this.accountName,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  final String accountCode;
  final String accountName;
  final String debit;
  final String credit;
  final String balance;

  factory TrialBalanceRow.fromJson(Map<String, dynamic> json) {
    return TrialBalanceRow(
      accountCode: json['account_code']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      debit: json['debit']?.toString() ?? '0',
      credit: json['credit']?.toString() ?? '0',
      balance: json['balance']?.toString() ?? '0',
    );
  }
}

class SettlementData {
  const SettlementData({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.partyType,
    required this.partyId,
    required this.amount,
    required this.status,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String periodStart;
  final String periodEnd;
  final String partyType;
  final int partyId;
  final String amount;
  final String status;
  final int centerId;
  final int regionId;

  bool get isDraft => status == 'draft';
  bool get isIssued => status == 'issued';

  factory SettlementData.fromJson(Map<String, dynamic> json) {
    return SettlementData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      periodStart: json['period_start']?.toString() ?? '',
      periodEnd: json['period_end']?.toString() ?? '',
      partyType: json['party_type']?.toString() ?? '',
      partyId: (json['party_id'] as num?)?.toInt() ?? 0,
      amount: json['amount']?.toString() ?? '0',
      status: json['status']?.toString() ?? 'draft',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class InvoiceData {
  const InvoiceData({
    required this.id,
    required this.number,
    required this.partyType,
    required this.partyId,
    required this.amount,
    required this.status,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String number;
  final String partyType;
  final int partyId;
  final String amount;
  final String status;
  final int centerId;
  final int regionId;

  bool get isDraft => status == 'draft';
  bool get isIssued => status == 'issued';
  bool get isVoid => status == 'void';

  factory InvoiceData.fromJson(Map<String, dynamic> json) {
    return InvoiceData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      number: json['number']?.toString() ?? '',
      partyType: json['party_type']?.toString() ?? '',
      partyId: (json['party_id'] as num?)?.toInt() ?? 0,
      amount: json['amount']?.toString() ?? '0',
      status: json['status']?.toString() ?? 'draft',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class CounselorSettlementSessionLine {
  const CounselorSettlementSessionLine({
    required this.id,
    required this.startAt,
    required this.status,
    required this.fee,
    required this.shareMode,
    required this.shareRate,
    required this.counselorShare,
    required this.centerShare,
  });

  final int id;
  final String startAt;
  final String status;
  final String fee;
  final String shareMode;
  final String shareRate;
  final String counselorShare;
  final String centerShare;

  factory CounselorSettlementSessionLine.fromJson(Map<String, dynamic> json) {
    return CounselorSettlementSessionLine(
      id: (json['id'] as num?)?.toInt() ?? 0,
      startAt: json['start_at']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      fee: json['fee']?.toString() ?? '0',
      shareMode: json['share_mode']?.toString() ?? '',
      shareRate: json['share_rate']?.toString() ?? '0',
      counselorShare: json['counselor_share']?.toString() ?? '0',
      centerShare: json['center_share']?.toString() ?? '0',
    );
  }
}

class CounselorSettlementTotals {
  const CounselorSettlementTotals({
    required this.gross,
    required this.counselorShareTotal,
    required this.centerShareTotal,
    required this.deductions,
    required this.netPayable,
    required this.sessionCount,
  });

  final String gross;
  final String counselorShareTotal;
  final String centerShareTotal;
  final String deductions;
  final String netPayable;
  final int sessionCount;

  factory CounselorSettlementTotals.fromJson(Map<String, dynamic> json) {
    return CounselorSettlementTotals(
      gross: json['gross']?.toString() ?? '0',
      counselorShareTotal: json['counselor_share_total']?.toString() ?? '0',
      centerShareTotal: json['center_share_total']?.toString() ?? '0',
      deductions: json['deductions']?.toString() ?? '0',
      netPayable: json['net_payable']?.toString() ?? '0',
      sessionCount: (json['session_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CounselorSettlementStatement {
  const CounselorSettlementStatement({
    required this.providerId,
    required this.providerName,
    required this.periodStart,
    required this.periodEnd,
    required this.sessions,
    required this.totals,
    this.readyLabel = 'فیش تسویه آماده',
  });

  final int providerId;
  final String providerName;
  final String periodStart;
  final String periodEnd;
  final List<CounselorSettlementSessionLine> sessions;
  final CounselorSettlementTotals totals;
  final String readyLabel;

  factory CounselorSettlementStatement.fromJson(Map<String, dynamic> json) {
    final rawSessions = json['sessions'];
    final sessions = rawSessions is List
        ? rawSessions
            .whereType<Map>()
            .map(
              (e) => CounselorSettlementSessionLine.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : <CounselorSettlementSessionLine>[];
    final totalsRaw = json['totals'];
    final totals = totalsRaw is Map
        ? CounselorSettlementTotals.fromJson(
            Map<String, dynamic>.from(totalsRaw),
          )
        : const CounselorSettlementTotals(
            gross: '0',
            counselorShareTotal: '0',
            centerShareTotal: '0',
            deductions: '0',
            netPayable: '0',
            sessionCount: 0,
          );
    return CounselorSettlementStatement(
      providerId: (json['provider_id'] as num?)?.toInt() ?? 0,
      providerName: json['provider_name']?.toString() ?? '',
      periodStart: json['period_start']?.toString() ?? '',
      periodEnd: json['period_end']?.toString() ?? '',
      sessions: sessions,
      totals: totals,
      readyLabel: json['ready_label']?.toString() ?? 'فیش تسویه آماده',
    );
  }
}

class PaymentLinkData {
  const PaymentLinkData({
    required this.trackingCode,
    required this.paymentUrl,
    required this.smsBody,
    required this.amount,
  });

  final String trackingCode;
  final String paymentUrl;
  final String smsBody;
  final String amount;

  factory PaymentLinkData.fromJson(Map<String, dynamic> json) {
    return PaymentLinkData(
      trackingCode: json['tracking_code']?.toString() ?? '',
      paymentUrl: json['payment_url']?.toString() ?? '',
      smsBody: json['sms_body']?.toString() ?? '',
      amount: json['amount']?.toString() ?? '0',
    );
  }
}

/// GW3-05 · transparent teaching fee slip (F-04).
class TeachingFeeEntryData {
  const TeachingFeeEntryData({
    required this.id,
    required this.instructorId,
    required this.courseId,
    required this.gradeCode,
    required this.baseAmount,
    required this.absenceDeduction,
    required this.otherDeductions,
    required this.finalAmount,
    required this.status,
    required this.breakdown,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int instructorId;
  final int? courseId;
  final String gradeCode;
  final int baseAmount;
  final int absenceDeduction;
  final int otherDeductions;
  final int finalAmount;
  final String status;
  final Map<String, dynamic> breakdown;
  final int centerId;
  final int regionId;

  factory TeachingFeeEntryData.fromJson(Map<String, dynamic> json) {
    final raw = json['breakdown'];
    return TeachingFeeEntryData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      instructorId: (json['instructor_id'] as num?)?.toInt() ?? 0,
      courseId: (json['course_id'] as num?)?.toInt(),
      gradeCode: json['grade_code']?.toString() ?? '',
      baseAmount: (json['base_amount'] as num?)?.toInt() ?? 0,
      absenceDeduction: (json['absence_deduction'] as num?)?.toInt() ?? 0,
      otherDeductions: (json['other_deductions'] as num?)?.toInt() ?? 0,
      finalAmount: (json['final_amount'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? '',
      breakdown: raw is Map
          ? Map<String, dynamic>.from(raw)
          : const <String, dynamic>{},
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}
