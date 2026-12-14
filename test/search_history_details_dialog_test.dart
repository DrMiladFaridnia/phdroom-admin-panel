// pages/test/search_history_details_dialog_test.dart
//
// دیالوگ «مشاهده جزییات» کارت‌های تب سابقهٔ جستجو.
//  - دسکتاپ/موبایل: بدون استثنا رندر شود.
//  - هر چه اسنپ‌شات دارد نمایش داده می‌شود؛ اگر اسنپ‌شاتِ سطح «خلاصه» چیزی
//    ندارد، یادداشت خالی می‌آید (هیچ بخش نصفه‌ای روی صفحه نمی‌ماند).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/views/search_history_details.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';

/// اسنپ‌شات کامل (سطح «پروفایل کامل» گیت).
SmartMatch _fullMatch() => SmartMatch.fromJson({
      'candidate': {
        'id': 77,
        'case_id': 12,
        'code': 'C-77',
        'full_name': 'سارا رضایی',
        'gender': 'female',
        'age': 29,
        'city': 'تهران',
        'province': 'تهران',
        'education': {'key': 'bachelor', 'label': 'کارشناسی'},
        'education_field': 'مهندسی معماری',
        'job': {'key': 'teacher', 'label': 'معلم'},
        'job_title': 'مدرس هنر',
        'income': {'key': '10_20', 'label': '۱۰ تا ۲۰ میلیون'},
        'employment': {'key': 'fullTime', 'label': 'شاغل تمام‌وقت'},
        'marital_status': {'key': 'neverMarried', 'label': 'مجرد'},
        'religiosity': {'key': 'religious', 'label': 'مذهبی'},
        'height': 168,
        'weight': 58,
        'hobbies': ['کوهنوردی', 'عکاسی'],
      },
      'scores': {
        'a_to_b': 85.0,
        'b_to_a': 95.0,
        'mutual': 90.0,
        'similarity': 80.0,
        'combined': 87.0,
      },
      'redlines': {
        'passed': false,
        'reasons': ['سن: مرد باید بزرگ‌تر از زن باشد'],
      },
      'breach': {'breached': true, 'reasons': ['تأهل قبلی']},
      'psych_summary': {'total': 2, 'high': 1, 'medium': 1, 'low': 0},
      'recommendation': 'گزینه نسبتاً مناسب',
      'report_text': 'گزارش متنی کاملِ تطابق',
      'profile_rows': [
        {'label': 'وضعیت تأهل', 'man_value': 'مجرد', 'woman_value': 'مجرد'},
        {'label': 'قد', 'man_value': '۱۷۵', 'woman_value': '۱۶۸'},
      ],
      'boy_priority_rows': [
        {'title': 'حداقل تحصیلات', 'importance': 'خط قرمز', 'boy_value': 'لیسانس'},
      ],
      'girl_priority_rows': [
        {
          'title': 'محل سکونت',
          'importance': 'مهم',
          'girl_value': 'تهران',
          'percent': 100,
        },
      ],
    });

/// اسنپ‌شات سطح «اطلاعات مهم»: گیتِ سرور ردیف‌های کامل/روان‌شناختی/خط‌قرمز
/// را بریده است — پس فقط فیلدهای پایهٔ کاندیدا و امتیاز می‌آید.
SmartMatch _essentialMatch() => SmartMatch.fromJson({
      'candidate': {
        'id': 91,
        'case_id': 30,
        'code': 'C-91',
        'full_name': 'امیر حسینی',
        'gender': 'male',
        'age': 34,
        'city': 'اصفهان',
        'province': 'اصفهان',
        'education': {'key': 'master', 'label': 'فوق‌لیسانس'},
        'job': {'key': 'engineer', 'label': 'مهندس'},
        'income': {'key': '20_40', 'label': '۲۰ تا ۴۰ میلیون'},
        'marital_status': {'key': 'neverMarried', 'label': 'مجرد'},
        'height': 182,
        'religiosity': {'key': 'believer', 'label': 'معتقد'},
        'employment': {'key': 'fullTime', 'label': 'شاغل تمام‌وقت'},
      },
      'scores': {'combined': 62.0},
      'redlines': {'passed': true, 'reasons': []},
      'breach': {'breached': false, 'reasons': []},
      'recommendation': '',
    });

/// اسنپ‌شاتی که هیچ داده‌ای ندارد (نه کاندیدا، نه امتیاز).
SmartMatch _emptyMatch() => SmartMatch.fromJson(const {});

Future<void> _pump(
  WidgetTester tester,
  double width,
  double height,
  SmartMatch match,
) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<DynamicThemeProvider>(
      create: (_) => DynamicThemeProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Vazirmatn'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSearchHistoryCandidateDetails(context, match),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('دسکتاپ: بخش‌های اسنپ‌شات کامل رندر می‌شود', (tester) async {
    await _pump(tester, 1536, 1024, _fullMatch());
    expect(tester.takeException(), isNull);

    expect(find.text('سارا رضایی'), findsOneWidget);
    expect(find.text('مشخصات'), findsOneWidget);
    expect(find.text('اولویت‌های این فرد'), findsOneWidget);
    expect(find.text('امتیاز تطابق'), findsOneWidget);
    expect(find.text('سازگاری روان‌شناختی'), findsOneWidget);
    expect(find.text('خط قرمزها'), findsOneWidget);
    expect(find.text('گزارش تطابق'), findsOneWidget);

    // ستونِ خودِ کاندیدا (زن) خوانده می‌شود، نه ستون طرف مقابل
    expect(find.text('۱۶۸'), findsOneWidget);
    // ردیف اولویتِ خودِ کاندیدا ( دختر ) — ردیف پسر نشان داده نمی‌شود
    expect(find.text('محل سکونت'), findsOneWidget);
    expect(find.text('حداقل تحصیلات'), findsNothing);
    expect(find.text('• سن: مرد باید بزرگ‌تر از زن باشد'), findsOneWidget);
    expect(find.text('گزارش متنی کاملِ تطابق'), findsOneWidget);
  });

  testWidgets('موبایل (۳۹۳): بدون overflow و بدون استثنا', (tester) async {
    await _pump(tester, 393, 852, _fullMatch());
    expect(tester.takeException(), isNull);
    expect(find.text('امتیاز تطابق'), findsOneWidget);
  });

  testWidgets('سطح «اطلاعات مهم»: فقط فیلدهای پایه و امتیاز، بدون خط‌قرمزها',
      (tester) async {
    await _pump(tester, 1536, 1024, _essentialMatch());
    expect(tester.takeException(), isNull);

    expect(find.text('مشخصات'), findsOneWidget);
    expect(find.text('فوق‌لیسانس'), findsOneWidget);
    expect(find.text('امتیاز تطابق'), findsOneWidget);
    // گیتِ سرور این‌ها را بریده → بخش ساخته نمی‌شود
    expect(find.text('اولویت‌های این فرد'), findsNothing);
    expect(find.text('سازگاری روان‌شناختی'), findsNothing);
    expect(find.text('خط قرمزها'), findsNothing);
    expect(find.text('گزارش تطابق'), findsNothing);
  });

  testWidgets('اسنپ‌شاتِ خالی: فقط یادداشت خالی، نه نیمه‌کاره', (tester) async {
    await _pump(tester, 1536, 1024, _emptyMatch());
    expect(tester.takeException(), isNull);
    expect(
      find.text('جزییات بیشتری برای این گزینه ثبت نشده است.'),
      findsOneWidget,
    );
    expect(find.text('مشخصات'), findsNothing);
    expect(find.text('امتیاز تطابق'), findsNothing);
    expect(find.text('گزارش تطابق'), findsNothing);
  });
}
