// test/pair_analysis_mapper_test.dart
//
// تست واحد مپر «تحلیل دو نفره» → داده‌ی داشبورد (buildSmartMatchDetailsFromPair)
// بدون تماس با شبکه؛ فقط تبدیل جواب API به SmartMatchDetails.

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_details.dart';

PairAnalysisResponse _sampleResponse() {
  Map<String, dynamic> person(String name, int age, String city) => {
        'candidate': {
          'id': 1,
          'full_name': name,
          'gender': 'male',
          'age': age,
          'city': city,
          'province': 'tehran',
          'education': {'key': 'bachelor', 'label': 'کارشناسی'},
          'job': {'key': 'teacher', 'label': 'معلم'},
          'job_title': null,
          'income': {'key': '10_20', 'label': '۱۰ تا ۲۰ میلیون'},
          'employment': {'key': 'fullTime', 'label': 'شاغل تمام‌وقت'},
          'marital_status': {'key': 'neverMarried', 'label': 'مجرد'},
          'religiosity': {'key': 'religious', 'label': 'مذهبی'},
          'hijab': {'key': 'fullManteau', 'label': 'مانتوی پوشیده'},
          'makeup': {'key': 'occasionally', 'label': 'گاهی'},
          'height': 175,
          'weight': 70,
          'hobbies': [],
        },
        'strictness': 50.0,
        'strictness_sections': {'faith': 60.0, 'job': 0.0},
        'consultant': null,
        'mediator': null,
      };

  return PairAnalysisResponse.fromJson({
    'person_a': person('علی محمدی', 32, 'تهران'),
    'person_b': person('سارا رضایی', 29, 'تهران'),
    'scores': {
      'a_to_b': 85.0,
      'b_to_a': 95.0,
      'mutual': 90.0,
      'compatibility': 80.0,
      'combined': 87.0,
    },
    'redlines': {
      'a_passes': false,
      'b_passes': true,
      'passed': false,
      'a_reasons': ['سن: مرد باید بزرگ‌تر از زن باشد'],
      'b_reasons': [],
      'a_annotated': [
        {'key': 'age_diff', 'title': 'اختلاف سنی', 'reason': 'سن: مرد باید بزرگ‌تر از زن باشد'}
      ],
      'b_annotated': [],
    },
    'a_to_b_details': [
      {'label': 'حداقل تحصیلات', 'score': 1.0, 'weight': 5, 'contribution': 5.0},
      {'label': 'محل سکونت', 'score': 0.0, 'weight': 3, 'contribution': 0.0},
    ],
    'b_to_a_details': [
      {'label': 'دین و مذهب', 'score': 1.0, 'weight': 5, 'contribution': 5.0},
    ],
    'compatibility_details': [
      {'label': 'نقش‌های جنسیتی', 'score': 0.5, 'weight': 2},
    ],
    'psych': {
      'summary': {'total': 1, 'high': 1, 'medium': 0, 'low': 0},
      'self_a': [],
      'self_b': [
        {'severity': 'high', 'category': 'self', 'message': 'هشدار روان‌شناختی نمونه'}
      ],
      'cross': [],
    },
    'extra_warnings': [
      {'level': 'warn', 'message': 'هشدار تکمیلی مهریه'}
    ],
    'recommendation': 'گزینه نسبتاً مناسب',
    'report_text': 'گزارش متنی کامل',
    'boy_priority_rows': [
      {
        'title': 'حداقل تحصیلات',
        'importance': 'خط قرمز',
        'boy_value': 'حداقل لیسانس',
        'girl_value': 'کارشناسی',
        'percent': 100,
        'match_label': 'تطابق',
      }
    ],
    'girl_priority_rows': [],
    'profile_rows': [
      {'label': 'وضعیت تأهل', 'man_value': 'مجرد', 'woman_value': 'مجرد'}
    ],
    'strictness': {
      'a': 50.0,
      'b': 50.0,
      'a_sections': {'faith': 60.0, 'job': 0.0},
      'b_sections': {'faith': 60.0, 'job': 0.0},
    },
  });
}

void main() {
  test('مپر داده‌ی داشبورد را از جواب API می‌سازد', () {
    final res = _sampleResponse();
    final details = buildSmartMatchDetailsFromPair(res);

    expect(details.man.name, 'علی محمدی');
    expect(details.woman.name, 'سارا رضایی');
    expect(details.matchPercent, '87٪');
    expect(details.matchLabel, 'تناسب خوب');
    expect(details.matchFraction, closeTo(0.87, 0.001));
    expect(details.reportText, 'گزارش متنی کامل');
    expect(details.aiSummary, 'گزینه نسبتاً مناسب');
  });

  test('ردیف‌های API مستقیم به داشبورد منتقل می‌شوند', () {
    final details = buildSmartMatchDetailsFromPair(_sampleResponse());
    expect(details.boyPriorityRows, isNotEmpty);
    expect(details.boyPriorityRows.first['title'], 'حداقل تحصیلات');
    expect(details.girlPriorityRows, isEmpty);
    expect(details.profileRows, isNotEmpty);
    expect(details.rows, isNotEmpty); // fallback از a_to_b_details
    expect(details.factors.length, 4);
  });

  test('هشدارها به تب AI منتقل می‌شوند', () {
    final details = buildSmartMatchDetailsFromPair(_sampleResponse());
    expect(details.aiWarnings, contains('خط قرمز علی محمدی: سن: مرد باید بزرگ‌تر از زن باشد'));
    expect(details.aiWarnings, contains('هشدار روان‌شناختی نمونه'));
    expect(details.aiWarnings, contains('هشدار تکمیلی مهریه'));
    expect(details.aiStrengths, contains('حداقل تحصیلات'));
    expect(details.aiConclusion, contains('نیاز به بررسی بیشتر'));
  });
}
