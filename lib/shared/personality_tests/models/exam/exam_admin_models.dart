// lib/app/models/exam/exam_admin_models.dart
//
// مدل‌های صفحات ادمین آزمون — دقیقاً منطبق بر پاسخ‌های
// personality_tests/serializers.py (ExamAdminSerializer،
// ExamResultAdminListSerializer، ExamResultSerializer).

class ExamAdminModel {
  final int id;
  final String name;
  final String examType;
  final String examTypeDisplay;
  final String? description;
  final int questionCount;
  final bool isActive;
  final num price;
  final bool isFree;
  final num effectivePrice;
  final int resultsCount;
  final int takersCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? image;

  const ExamAdminModel({
    required this.id,
    required this.name,
    required this.examType,
    required this.examTypeDisplay,
    this.description,
    required this.questionCount,
    required this.isActive,
    required this.price,
    required this.isFree,
    required this.effectivePrice,
    required this.resultsCount,
    required this.takersCount,
    this.createdAt,
    this.updatedAt,
    this.image,
  });

  bool get showPrice => !isFree && effectivePrice > 0;

  factory ExamAdminModel.fromJson(Map<String, dynamic> j) => ExamAdminModel(
        id: _num(j['id'])?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        examType: j['exam_type']?.toString() ?? '',
        examTypeDisplay:
            j['exam_type_display']?.toString() ?? j['exam_type']?.toString() ?? '',
        description: j['description']?.toString(),
        questionCount: _num(j['question_count'])?.toInt() ?? 0,
        isActive: j['is_active'] == true,
        // DRF مقدار DecimalField را رشته («0»، «100000») می‌فرستد.
        price: _num(j['price']) ?? 0,
        isFree: j['is_free'] == true,
        effectivePrice: _num(j['effective_price']) ?? 0,
        resultsCount: _num(j['results_count'])?.toInt() ?? 0,
        takersCount: _num(j['takers_count'])?.toInt() ?? 0,
        createdAt: _dt(j['created_at']),
        updatedAt: _dt(j['updated_at']),
        image: j['image']?.toString(),
      );
}

/// ردیف سبک جدول «آزمون‌دهندگان» — بدون JSONهای سنگین.
class ExamResultRow {
  final int id;
  final int customer;
  final String customerUsername;
  final String customerFullName;
  final int exam;
  final String examName;
  final String examType;
  final DateTime? testDate;
  final bool isInterpreted;
  final String? resultSummary;
  final int? centerId;
  final int? regionId;

  const ExamResultRow({
    required this.id,
    required this.customer,
    required this.customerUsername,
    required this.customerFullName,
    required this.exam,
    required this.examName,
    required this.examType,
    this.testDate,
    required this.isInterpreted,
    this.resultSummary,
    this.centerId,
    this.regionId,
  });

  factory ExamResultRow.fromJson(Map<String, dynamic> j) => ExamResultRow(
        id: _num(j['id'])?.toInt() ?? 0,
        customer: _num(j['customer'])?.toInt() ?? 0,
        customerUsername: j['customer_username']?.toString() ?? '',
        customerFullName:
            j['customer_full_name']?.toString() ?? j['customer_username']?.toString() ?? '',
        exam: _num(j['exam'])?.toInt() ?? 0,
        examName: j['exam_name']?.toString() ?? '',
        examType: j['exam_type']?.toString() ?? '',
        testDate: _dt(j['test_date']),
        isInterpreted: j['is_interpreted'] == true,
        resultSummary: j['result_summary']?.toString(),
        centerId: _num(j['center_id'])?.toInt(),
        regionId: _num(j['region_id'])?.toInt(),
      );
}

/// جزئیات کامل نتیجه — ورودی دیالوگ «نتیجه آزمون کاربر».
class ExamResultDetail {
  final int id;
  final int customer;
  final String customerUsername;
  final String examName;
  final String examType;
  final DateTime? testDate;
  final bool isInterpreted;
  final String? resultSummary;
  final String? interpretation;
  final Map<String, dynamic> answersDict;
  final List<dynamic> testResult;
  final Map<String, dynamic> rawScores;
  final Map<String, dynamic> standardizedScores;
  final Map<String, dynamic> aiInterpretations;

  const ExamResultDetail({
    required this.id,
    required this.customer,
    required this.customerUsername,
    required this.examName,
    required this.examType,
    this.testDate,
    required this.isInterpreted,
    this.resultSummary,
    this.interpretation,
    required this.answersDict,
    required this.testResult,
    required this.rawScores,
    required this.standardizedScores,
    required this.aiInterpretations,
  });

  factory ExamResultDetail.fromJson(Map<String, dynamic> j) => ExamResultDetail(
        id: _num(j['id'])?.toInt() ?? 0,
        customer: _num(j['customer'])?.toInt() ?? 0,
        customerUsername: j['customer_username']?.toString() ?? '',
        examName: j['exam_name']?.toString() ?? '',
        examType: j['exam_type']?.toString() ?? '',
        testDate: _dt(j['test_date']),
        isInterpreted: j['is_interpreted'] == true,
        resultSummary: j['result_summary']?.toString(),
        interpretation: j['interpretation']?.toString(),
        answersDict: _map(j['answers_dict']),
        testResult: j['test_result'] is List ? j['test_result'] as List<dynamic> : const [],
        rawScores: _map(j['raw_scores']),
        standardizedScores: _map(j['standardized_scores']),
        aiInterpretations: _map(j['ai_interpretations']),
      );

  /// merge پاسخ سرور روی ردیف لیست — نام/آزمون هیچ‌گاه گم نمی‌شود.
  factory ExamResultDetail.fromRow(ExamResultRow row) => ExamResultDetail(
        id: row.id,
        customer: row.customer,
        customerUsername: row.customerUsername,
        examName: row.examName,
        examType: row.examType,
        testDate: row.testDate,
        isInterpreted: row.isInterpreted,
        resultSummary: row.resultSummary,
        answersDict: const {},
        testResult: const [],
        rawScores: const {},
        standardizedScores: const {},
        aiInterpretations: const {},
      );

  ExamResultDetail mergedWith(ExamResultDetail? server) {
    if (server == null) return this;
    return ExamResultDetail(
      id: server.id,
      customer: server.customer,
      customerUsername: server.customerUsername.isNotEmpty
          ? server.customerUsername
          : customerUsername,
      examName: server.examName.isNotEmpty ? server.examName : examName,
      examType: server.examType.isNotEmpty ? server.examType : examType,
      testDate: server.testDate ?? testDate,
      isInterpreted: server.isInterpreted,
      resultSummary: server.resultSummary ?? resultSummary,
      interpretation: server.interpretation ?? interpretation,
      answersDict: server.answersDict,
      testResult: server.testResult,
      rawScores: server.rawScores,
      standardizedScores: server.standardizedScores,
      aiInterpretations: server.aiInterpretations,
    );
  }

  /// پاسخ‌های عددی سوالات ({'1': 'الف', ...}) مرتب‌شده.
  List<MapEntry<String, dynamic>> get questionAnswers {
    final entries = answersDict.entries
        .where((e) => int.tryParse(e.key) != null)
        .toList();
    entries.sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key)));
    return entries;
  }

  /// کلیدهای جمعیت‌شناختی شاکله (در صورت وجود).
  Map<String, String> get demographics {
    const labels = {
      'gender': 'جنسیت',
      'marital_status': 'وضعیت تاهل',
      'age': 'سن',
      'education': 'تحصیلات',
    };
    final out = <String, String>{};
    for (final e in labels.entries) {
      final v = answersDict[e.key]?.toString().trim();
      if (v != null && v.isNotEmpty) out[e.value] = v;
    }
    return out;
  }
}

num? _num(dynamic v) => switch (v) {
      num n => n,
      String s => num.tryParse(s.trim()),
      _ => null,
    };

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
