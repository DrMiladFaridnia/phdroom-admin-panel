// lib/app/pages/customer/smart_match_dashboard/smart_match_details.dart
//
// مدل داده‌ای که صفحه SmartMatchDashboardView برای نمایش جزئیات یک تطابق
// از بیرون دریافت می‌کند (از کارت نتایج جستجوی هوشمند یا تحلیل دو نفره).

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';

class SmartMatchPerson {
  final String name;
  final String meta; // مثال: «۲۹ ساله | تهران»
  final String job;
  final String education;
  final String? photoUrl;

  const SmartMatchPerson({
    required this.name,
    required this.meta,
    required this.job,
    this.education = 'نامشخص',
    this.photoUrl,
  });
}

class SmartMatchRowData {
  final String num;
  final String title;
  final String importanceLabel;
  final String boyPriority;
  final String girlAnswer;
  final double percent; // 0..1
  final String matchLabel;
  final String note;
  final bool girlCheck;

  const SmartMatchRowData({
    required this.num,
    required this.title,
    required this.importanceLabel,
    required this.boyPriority,
    required this.girlAnswer,
    required this.percent,
    required this.matchLabel,
    required this.note,
    this.girlCheck = true,
  });
}

class SmartMatchProfileRow {
  final String label;
  final String manValue;
  final String womanValue;

  const SmartMatchProfileRow({
    required this.label,
    required this.manValue,
    required this.womanValue,
  });
}

class SmartMatchFactor {
  final String name;
  final String description;
  final double fraction; // 0..1
  final String percent; // مثال: '۹۲٪'
  final String status;

  const SmartMatchFactor({
    required this.name,
    required this.description,
    required this.fraction,
    required this.percent,
    required this.status,
  });
}

class SmartMatchDetails {
  final SmartMatchPerson man;
  final SmartMatchPerson woman;
  final double matchFraction; // 0..1
  final String matchPercent; // مثال: '۹۲٪'
  final String matchLabel;

  /// آیا هر دو طرف خط قرمزهای همدیگر را رد کرده‌اند؟
  final bool redlinesPassed;

  final List<SmartMatchRowData> rows;
  final List<SmartMatchProfileRow> profiles;
  final List<SmartMatchFactor> factors;

  /// ردیف‌های کامل جدول اولویت پسر نسبت به دختر (a_to_b) — خروجی API
  final List<Map<String, dynamic>> boyPriorityRows;

  /// ردیف‌های کامل جدول اولویت دختر نسبت به پسر (b_to_a) — خروجی API
  final List<Map<String, dynamic>> girlPriorityRows;

  /// ردیف‌های کامل جدول مشخصات (همه فیلدهای مدل customer) — خروجی API
  final List<Map<String, dynamic>> profileRows;

  final String aiSummary;
  final String aiConclusion;
  final List<String> aiStrengths;
  final List<String> aiWarnings;
  final List<String> aiTips;
  final String reportText;

  /// شناسه متقاضی‌ها (برای خواندن وضعیت معرفی/وساطت)
  final int? customerAId;
  final int? customerBId;

  /// پرونده‌ی متقاضیِ مبدا (که برایش جستجو شده) — برای بازگشت بعد از معرفی
  final int? sourceCaseId;

  const SmartMatchDetails({
    required this.man,
    required this.woman,
    required this.matchFraction,
    required this.matchPercent,
    required this.matchLabel,
    this.redlinesPassed = false,
    this.rows = const [],
    this.profiles = const [],
    this.factors = const [],
    this.boyPriorityRows = const [],
    this.girlPriorityRows = const [],
    this.profileRows = const [],
    this.aiSummary = '',
    this.aiConclusion = '',
    this.aiStrengths = const [],
    this.aiWarnings = const [],
    this.aiTips = const [],
    this.reportText = '',
    this.customerAId,
    this.customerBId,
    this.sourceCaseId,
  });
}

// ============================================================
// تبدیل جواب کامل «تحلیل دو نفره» (pair-analysis API) به داده‌ی داشبورد
// ============================================================

/// ساخت SmartMatchDetails از جواب کامل تحلیل دو نفره (A و B مشخص).
SmartMatchDetails buildSmartMatchDetailsFromPair(PairAnalysisResponse res) {
  final scores = res.scores;
  final combined = scores.combined;

  // تعیین جنسیت از داده‌های بک‌اند (نه از ترتیب A/B)
  final personA = res.personA;
  final personB = res.personB;
  final bool aIsMale = personA.candidate.gender == 'male' ||
      (personA.candidate.gender != 'female' &&
          personB.candidate.gender == 'female');

  final man = aIsMale ? personA : personB;
  final woman = aIsMale ? personB : personA;

  // ردیف‌های اولویت بک‌اند با کلیدهای boy_value/girl_value نسبت به A/B ساخته شده‌اند.
  // اگر A دختر باشد باید کلیدها جابه‌جا شوند تا همیشه boy_value = اولویت پسر و
  // girl_value = پاسخ دختر باشد.
  List<Map<String, dynamic>> swapRoles(List<Map<String, dynamic>> rows) {
    return rows.map((r) {
      return {
        ...r,
        'boy_value': r['girl_value'],
        'girl_value': r['boy_value'],
      };
    }).toList();
  }

  final boyPriorityRows = aIsMale
      ? res.boyPriorityRows
      : swapRoles(res.girlPriorityRows);
  final girlPriorityRows = aIsMale
      ? res.girlPriorityRows
      : swapRoles(res.boyPriorityRows);

  final manName = man.candidate.fullName.isEmpty
      ? 'فرد اول'
      : man.candidate.fullName;
  final womanName = woman.candidate.fullName.isEmpty
      ? 'فرد دوم'
      : woman.candidate.fullName;
  final manAge = man.candidate.age != null ? '${man.candidate.age} ساله' : '—';
  final womanAge = woman.candidate.age != null ? '${woman.candidate.age} ساله' : '—';
  final manCity = (man.candidate.city?.isNotEmpty ?? false) ? man.candidate.city! : '—';
  final womanCity = (woman.candidate.city?.isNotEmpty ?? false) ? woman.candidate.city! : '—';
  final manJob = man.candidate.job.label.isEmpty
      ? (man.candidate.jobTitle ?? 'نامشخص')
      : man.candidate.job.label;
  final womanJob = woman.candidate.job.label.isEmpty
      ? (woman.candidate.jobTitle ?? 'نامشخص')
      : woman.candidate.job.label;
  final manEdu = man.candidate.education.label.isEmpty
      ? (man.candidate.educationField?.isNotEmpty ?? false
          ? man.candidate.educationField!
          : 'نامشخص')
      : man.candidate.education.label;
  final womanEdu = woman.candidate.education.label.isEmpty
      ? (woman.candidate.educationField?.isNotEmpty ?? false
          ? woman.candidate.educationField!
          : 'نامشخص')
      : woman.candidate.education.label;

  // برچسب تطابق بر اساس امتیاز ترکیبی
  final matchLabel = combined >= 75
      ? 'تناسب خوب'
      : combined >= 60
          ? 'تناسب متوسط'
          : 'نیاز به بررسی';

  // امتیازهای جهت‌دار
  final double manToWoman = aIsMale ? scores.aToB : scores.bToA;
  final double womanToMan = aIsMale ? scores.bToA : scores.aToB;

  // عوامل (فاکتورهای) تطابق — بدون نویسه‌های انگلیسی
  final factors = <SmartMatchFactor>[
    SmartMatchFactor(
      name: 'تطابق $womanName با اولویت‌های $manName',
      description: 'درصدی که مشخصات $womanName با معیارهای $manName همخوانی دارد',
      fraction: (womanToMan / 100).clamp(0.0, 1.0),
      percent: '${womanToMan.round()}٪',
      status: womanToMan >= 75 ? 'تطابق خوب' : 'تطابق متوسط',
    ),
    SmartMatchFactor(
      name: 'تطابق $manName با اولویت‌های $womanName',
      description: 'درصدی که مشخصات $manName با معیارهای $womanName همخوانی دارد',
      fraction: (manToWoman / 100).clamp(0.0, 1.0),
      percent: '${manToWoman.round()}٪',
      status: manToWoman >= 75 ? 'تطابق خوب' : 'تطابق متوسط',
    ),
    SmartMatchFactor(
      name: 'سازگاری متقابل اولویت‌ها',
      description: 'میانگین هندسی تطابق دوطرفه',
      fraction: (scores.mutual / 100).clamp(0.0, 1.0),
      percent: '${scores.mutual.round()}٪',
      status: scores.mutual >= 75 ? 'سازگاری خوب' : 'سازگاری متوسط',
    ),
    SmartMatchFactor(
      name: 'سازگاری سبک زندگی و ارزش‌ها',
      description: 'هماهنگی در نگرش‌ها، ارزش‌ها و سبک زندگی',
      fraction: (scores.similarity / 100).clamp(0.0, 1.0),
      percent: '${scores.similarity.round()}٪',
      status: scores.similarity >= 75 ? 'سازگاری خوب' : 'سازگاری متوسط',
    ),
  ];

  // هشدارهای روان‌شناختی + تکمیلی — بدون A/B انگلیسی
  final aiWarnings = <String>[
    ...res.redlines.aReasons.map((r) => 'خط قرمز ${aIsMale ? manName : womanName}: $r'),
    ...res.redlines.bReasons.map((r) => 'خط قرمز ${aIsMale ? womanName : manName}: $r'),
    ...res.psych.selfA.map((w) => w.message),
    ...res.psych.selfB.map((w) => w.message),
    ...res.psych.cross.map((w) => w.message),
    ...res.extraWarnings.map((w) => w.message),
  ].where((m) => m.trim().isNotEmpty).toList();

  // نقاط قوت — از جزئیات A→B (همیشه جهت A است)
  final aiStrengths = res.aToBDetails
      .where((d) => d.score >= 0.8 && d.weight >= 3)
      .map((d) => d.label)
      .where((l) => l.trim().isNotEmpty)
      .toList();

    return SmartMatchDetails(
      customerAId: personA.candidate.id,
      customerBId: personB.candidate.id,
      // پرونده‌ی متقاضی A برای بازگشت به کیس دیتیل بعد از معرفی
      sourceCaseId: personA.candidate.caseId,
    man: SmartMatchPerson(name: manName, meta: '$manAge | $manCity', job: manJob, education: manEdu),
    woman: SmartMatchPerson(
        name: womanName, meta: '$womanAge | $womanCity', job: womanJob, education: womanEdu),
    matchFraction: (combined / 100).clamp(0.0, 1.0),
    matchPercent: '${combined.round()}٪',
    matchLabel: matchLabel,
    redlinesPassed: res.redlines.passed,
    boyPriorityRows: boyPriorityRows,
    girlPriorityRows: girlPriorityRows,
    // profile_rows بک‌اند همیشه man_value=مشخصات A و woman_value=مشخصات B است.
    // اگر A دختر باشد باید مقادیر جابه‌جا شوند.
    profileRows: _orderedProfileRows(
      base: aIsMale
          ? res.profileRows
          : res.profileRows
              .map((r) => {
                    ...r,
                    'man_value': r['woman_value'],
                    'woman_value': r['man_value'],
                  })
              .toList(),
      manAge: manAge,
      womanAge: womanAge,
      manCity: manCity,
      womanCity: womanCity,
      manEdu: manEdu,
      womanEdu: womanEdu,
    ),
    // fallback: ردیف‌های اولویت (زمانی که map API خالی است)
    rows: res.aToBDetails.asMap().entries.map((e) {
      final d = e.value;
      return SmartMatchRowData(
        num: '${e.key + 1}',
        title: d.label,
        importanceLabel: d.weight >= 4 ? 'بسیار مهم' : 'مهم',
        boyPriority: d.label,
        girlAnswer: '${(d.score * 100).round()}٪',
        percent: d.score.clamp(0.0, 1.0),
        matchLabel: d.score >= 0.8 ? 'تطابق' : 'نسبی',
        note: d.label,
        girlCheck: d.score >= 0.6,
      );
    }).toList(),
    profiles: res.profileRows.isEmpty
        ? [
            SmartMatchProfileRow(label: 'نام', manValue: manName, womanValue: womanName),
            SmartMatchProfileRow(label: 'سن', manValue: manAge, womanValue: womanAge),
            SmartMatchProfileRow(label: 'شهر', manValue: manCity, womanValue: womanCity),
            SmartMatchProfileRow(label: 'تحصیلات', manValue: manEdu, womanValue: womanEdu),
            SmartMatchProfileRow(label: 'شغل', manValue: manJob, womanValue: womanJob),
            SmartMatchProfileRow(
                label: 'تطابق کلی', manValue: '—', womanValue: '${combined.round()}٪'),
          ]
        : const [],
    factors: factors,
    aiSummary: res.recommendation,
    aiConclusion: res.redlines.passed && res.psychSummary.high == 0
        ? 'این تطابق از نظر معیارهای اصلی قوی است و برای ادامه فرایند مناسب است.'
        : 'این تطابق نیاز به بررسی بیشتر دارد؛ موارد ذکر شده را در نظر بگیرید.',
    aiStrengths: aiStrengths,
    aiWarnings: aiWarnings,
    aiTips: [
      'پیشنهاد می‌شود قبل از تصمیم نهایی، جلسه مشاوره و گفتگوی مستقیم برگزار شود.',
      'اختلاف‌های جزئی در معیارهای ذکرشده را با گفتگو بررسی کنید.',
    ],
    reportText: res.reportText,
  );
}

/// مرتب‌سازی ردیف‌های جدول مشخصات: سن، شهر و تحصیلات در ابتدا (به ترتیب)،
/// سپس بقیه فیلدهای پروفایل از API.
List<Map<String, dynamic>> _orderedProfileRows({
  required List<Map<String, dynamic>> base,
  required String manAge,
  required String womanAge,
  required String manCity,
  required String womanCity,
  required String manEdu,
  required String womanEdu,
}) {
  const priorityLabels = {'سن', 'شهر', 'تحصیلات'};
  final baseRows = base.where((r) {
    final label = (r['label'] as String?) ?? '';
    return !priorityLabels.contains(label);
  }).toList();

  return [
    {
      'label': 'سن',
      'man_value': manAge,
      'woman_value': womanAge,
    },
    {
      'label': 'شهر',
      'man_value': manCity,
      'woman_value': womanCity,
    },
    {
      'label': 'تحصیلات',
      'man_value': manEdu,
      'woman_value': womanEdu,
    },
    ...baseRows,
  ];
}
