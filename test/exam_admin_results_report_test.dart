// test/exam_admin_results_report_test.dart
//
// دو نقطهٔ رگرسیون ادمین آزمون‌های شخصیت:
// ۱) DRF مقدار DecimalField قیمت را رشته («۱۵۰۰۰» به شکل لاتین) می‌فرستد؛
//    صفحهٔ «مدیریت آزمون‌ها» نباید با TypeError بشکند (باگ اسکرین‌شات ۲۰۲۶-۰۹-۲۶).
// ۲) کلیک روی ردیف نتیجه در «آزمون‌دهندگان» باید همان گزارش کامل مشتری
//    (PersonalityTestResultView) را باز کند و از endpoint نتیجه بخواند.
// ۳) شلِ همان دیالوگ باید کیت ادمین باشد (KitModal با هدر/فوتر کیت) و
//    کارت‌های خلاصه‌اش دادهٔ واقعی نتیجه را نشان بدهند، نه عدد ثابت.
// ۴) همان شل روی موبایل به شیت کیت می‌رود، و آزمون PMC دکمهٔ PDFِ بی‌کار
//    در فوتر نمی‌گیرد.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/personality_tests/models/exam/exam_admin_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/personality_tests/pages/exam/exam_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/personality_tests/pages/exam/exam_result_management_desktop_view.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/personality_test_result_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// قیمت رشته‌ای — دقیقاً همان چیزی که DRF DecimalField تولید می‌کند.
const _examJson = {
  'id': 3,
  'name': 'آزمون شخصیت نئو',
  'exam_type': 'NEO',
  'exam_type_display': 'شخصیت',
  'description': 'نسخهٔ کوتاه آزمایشی',
  'question_count': 240,
  'is_active': true,
  'price': '150000',
  'is_free': false,
  'effective_price': '150000',
  'results_count': 2,
  'takers_count': 2,
  'created_at': '2026-09-01T10:00:00Z',
  'updated_at': '2026-09-01T10:00:00Z',
};

const _resultRowJson = {
  'id': 7,
  'customer': 3,
  'customer_username': 'alireza',
  'customer_full_name': 'علیرضا نادری',
  'exam': 3,
  'exam_name': 'آزمون شخصیت نئو',
  'exam_type': 'NEO',
  'test_date': '2026-09-20T10:00:00Z',
  'is_interpreted': true,
  'result_summary': 'نمرهٔ کل ۵۵',
  'center_id': 1,
  'region_id': 1,
};

/// جزئیات نتیجه — ai_interpretations همهٔ عوامل را پوشش می‌دهد تا
/// درخواست‌های AI در تست زده نشوند.
final _neoDetailJson = {
  'id': 7,
  'customer': 3,
  'customer_username': 'alireza',
  'moshaver_username': 'moshaver1',
  'exam_name': 'آزمون شخصیت نئو',
  'exam_type': 'NEO',
  'test_date': '2026-09-20T10:00:00Z',
  'is_interpreted': true,
  'result_summary': 'نمرهٔ کل ۵۵',
  'interpretation': 'تفسیر کلی نمونه برای تست',
  'raw_scores': {
    'N': {'name': 'روان‌رنجوری', 't': 55, 'level': 'متوسط'},
    'E': {'name': 'برون‌گرایی', 't': 72, 'level': 'بالا'},
  },
  'standardized_scores': {
    'N': {'t': 55, 'level': 'متوسط'},
    'E': {'t': 72, 'level': 'بالا'},
  },
  'ai_interpretations': {
    'N': 'تحلیل کوتاه عامل روان‌رنجوری',
    'E': 'تحلیل کوتاه عامل برون‌گرایی',
  },
  'answers_dict': const <String, dynamic>{'1': 'الف', '2': 'ب'},
  'test_result': <dynamic>[],
};

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> captured = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured.add(options);
    final p = options.path;
    if (p.contains('admin/exams')) {
      return _paginated([_examJson]);
    }
    if (RegExp(r'admin/results/\d+/$').hasMatch(p)) {
      return _envelope(_neoDetailJson);
    }
    if (p.contains('admin/results')) {
      return _paginated([_resultRowJson]);
    }
    if (p.contains('api/personality-tests/results/')) {
      return _envelope(_neoDetailJson);
    }
    return _envelope(const {'results': [], 'count': 0});
  }
}

ResponseBody _jsonBody(Object body, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody _envelope(Object data) => _jsonBody({
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': data,
});

/// پاکت paginated_response بک‌اند (api/common/responses.py).
ResponseBody _paginated(List<Object> rows) => _envelope({
  'results': rows,
  'count': rows.length,
  'total_pages': 1,
  'current_page': 1,
  'has_next': false,
  'has_previous': false,
});

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => CenterProvider())],
      child: ResponsiveBreakpoints.builder(
        breakpoints: [
          for (final name in BreakpointName.values)
            Breakpoint(start: name.start, end: name.end, name: name.name),
        ],
        child: MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: page,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// صفحهٔ بازکنندهٔ دیالوگ — برای آزمودن خودِ شل (بدون جدول نتایج).
class _OpenerPage extends StatelessWidget {
  const _OpenerPage({required this.testType, required this.data});
  final String testType;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => PersonalityTestResultView.show(
            context,
            resultData: data,
            testType: testType,
          ),
          child: const Text('باز کردن گزارش'),
        ),
      ),
    );
  }
}

/// دادهٔ PMC — پاسخ‌نامهٔ مشاورهٔ پیش از ازدواج.
final _pmcDetailJson = {
  'id': 9,
  'customer': 3,
  'customer_username': 'alireza',
  'moshaver_username': 'moshaver1',
  'exam_name': 'آزمون مشاوره پیش از ازدواج',
  'exam_type': 'PMC',
  'test_date': '2026-09-21T10:00:00Z',
  'is_interpreted': false,
  'result_summary': '',
  'raw_scores': const <String, dynamic>{},
  'ai_interpretations': const <String, dynamic>{},
  'answers_dict': const <String, dynamic>{'1': 'موافق'},
  'created_at': '2026-09-21T10:00:00Z',
  'updated_at': '2026-09-21T10:25:00Z',
};

// ============================================================
// گزارش کتل ۱۶ عاملی — سه باگِ دیده‌شده در تصویرِ کاربر:
// ۱) حروف انگلیسی بی‌معنی («مردم‌آزی (A)»، «Q (Q)») در فهرست مطالب و
//    محورهای نمودار؛ ۲) عنوان‌های داخل کروشهٔ تحلیل جامع که باید کارت
//    شوند؛ ۳) نبودِ نمودار راداری در تب «نمودارها».
// دادهٔ این بخش عمداً کاستیِ قدیمی را دارد: `name` بعضی عوامل همان کدِ
// خام است و یک شاخصِ ناشناخته («Q») اصلاً در رجستری نیست.
// ============================================================

/// متن تحلیل جامع — همان قالبی که پرامپت جدید تولید می‌کند: عنوانِ
/// کروشه‌ای در خطِ خودش، بدنهٔ بدون هیچ نمادِ انگلیسی.
const _cattellAiOverall =
    'نمونه در هستهٔ شخصیت الگوی نسبتاً ثابتی دارد.\n\n'
    '[تحلیل هسته شخصیت و تعامل عوامل]\n'
    'تعامل عواملِ اصلی، الگوی رفتاری منسجمی می‌سازد.\n\n'
    '[بررسی الگوهای رفتاری و اجتماعی]\n'
    'در گروه‌ها نقش فعالی بر عهده می‌گیرد.';

final _cattellDetailJson = <String, dynamic>{
  'id': 12,
  'customer': 3,
  'customer_username': 'علیرضا نادری',
  'moshaver_username': 'moshaver1',
  'exam_name': 'آزمون ۱۶ عامل شخصیتی کتل',
  'exam_type': 'CATTELL',
  'test_date': '2026-09-22T10:00:00Z',
  'is_interpreted': true,
  'result_summary': 'نمرهٔ کل ۲۶',
  'interpretation': _cattellAiOverall,
  'raw_scores': <String, dynamic>{
    'A': {'name': 'مردم‌آزی', 'sten': 8, 'level': 'بالا'},
    'C': {'name': 'C', 'sten': 4, 'level': 'متوسط'},
    'E': {'name': 'E', 'sten': 9, 'level': 'بالا'},
    'Q': {'name': 'Q', 'sten': 5, 'level': 'متوسط'},
  },
  // رجستری فقط شاخص‌های واقعی را می‌شناسد؛ «Q» در آن نیست و سرور هم
  // برچسبی برایش نمی‌سازد.
  'factor_labels': <String, dynamic>{
    'A': {'name': 'مردم‌آزی', 'high': 'مردم‌آمیزی', 'low': 'مردم‌گریزی'},
    'C': {'name': 'پایداری هیجانی', 'high': 'هیجان‌پذیر', 'low': 'هیجانی'},
    'E': {'name': 'سلطه‌گری', 'high': 'سلطه‌گر', 'low': 'سلطه‌پذیر'},
  },
  // شکلِ واقعیِ بک‌اند: استانداردِ کتل تودرتو است، نه صاف.
  'standardized_scores': <String, dynamic>{
    'primary': {'A': 8, 'C': 4, 'E': 5, 'Q': 5},
  },
  'ai_interpretations': <String, dynamic>{
    'A': 'تحلیل کوتاه عامل مردم‌آزی',
    'C': 'تحلیل کوتاه عامل پایداری هیجانی',
    'E': 'تحلیل کوتاه عامل سلطه‌گری',
    'Q': 'تحلیل کوتاه شاخص ناشناخته',
  },
  'answers_dict': const <String, dynamic>{'1': 'الف', '2': 'ب', '3': 'پ'},
  'test_result': <dynamic>[],
};

class _CattellAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (RegExp(r'results/\d+/$').hasMatch(options.path)) {
      return _envelope(_cattellDetailJson);
    }
    // هیچ درخواست AI در این تست مجاز نیست — پاکتِ خالی آن را لو می‌دهد.
    return _envelope(const {'results': [], 'count': 0});
  }
}

/// همان کار، برای هر نوع آزمونی: `results/<id>/` همان دیکتِ خواسته‌شده را
/// می‌دهد (تا `_FakeAdapter`ِ نئو، نوع آزمونِ تستِ دیگری را عوض نکند).
class _DetailAdapter implements HttpClientAdapter {
  _DetailAdapter(this.detail);
  final Map<String, dynamic> detail;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (RegExp(r'results/\d+/$').hasMatch(options.path)) {
      return _envelope(detail);
    }
    return _envelope(const {'results': [], 'count': 0});
  }
}

/// رشتهٔ هر Textِ روی صفحه — عنوان‌ها و بدنه‌ها همه با `data` ساخته می‌شوند.
List<String> _visibleTexts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? '')
    .where((s) => s.isNotEmpty)
    .toList();

/// کدهای روان‌سنجیِ لاتین: تک‌حرفِ تنها (A..Z) و Q1..Q4. واژه‌های واقعی
/// مثل «AI»، «NEO» و «CATTELL» با این الگو نمی‌افتند، چون تک‌حرفِ
/// محدودشده با فاصله/پرانتز نیستند.
final _factorCodePattern = RegExp(
  r'(^|[\s(/])([A-Z])(?=$|[\s/,).])|\bQ[1-4]\b',
);

final _bracketTitlePattern = RegExp(r'\[[^\]\n]{2,140}\]');

List<String> _latinFactorCodes(WidgetTester tester) =>
    _visibleTexts(tester).where(_factorCodePattern.hasMatch).toList();

List<String> _bracketedTexts(WidgetTester tester) =>
    _visibleTexts(tester).where(_bracketTitlePattern.hasMatch).toList();

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('مدل ادمین آزمون — Decimal رشته‌ای', () {
    test('ExamAdminModel.fromJson قیمت رشته‌ای را می‌پذیرد', () {
      final m = ExamAdminModel.fromJson(const {
        'id': 3,
        'name': 'نئو',
        'exam_type': 'NEO',
        'question_count': '240',
        'is_active': true,
        'price': '150000',
        'is_free': false,
        'effective_price': '150000',
        'results_count': '2',
        'takers_count': '2',
      });
      expect(m.id, 3);
      expect(m.price, 150000);
      expect(m.effectivePrice, 150000);
      expect(m.questionCount, 240);
      expect(m.resultsCount, 2);
      expect(m.takersCount, 2);
    });

    test('ExamAdminModel.fromJson عدد واقعی را دست‌نخورده می‌گیرد', () {
      final m = ExamAdminModel.fromJson(const {
        'id': 1,
        'price': 90000.0,
        'effective_price': 0,
        'is_free': true,
      });
      expect(m.price, 90000);
      expect(m.effectivePrice, 0);
    });

    test('ExamResultRow.fromJson شناسه‌های رشته‌ای', () {
      final r = ExamResultRow.fromJson(const {
        'id': '7',
        'customer': '3',
        'customer_username': 'x',
        'exam': '3',
        'exam_name': 'نئو',
        'exam_type': 'NEO',
        'is_interpreted': true,
        'center_id': '1',
        'region_id': '1',
      });
      expect(r.id, 7);
      expect(r.customer, 3);
      expect(r.exam, 3);
      expect(r.centerId, 1);
      expect(r.regionId, 1);
    });
  });

  group('صفحهٔ مدیریت آزمون‌ها — بدون TypeError', () {
    testWidgets('قیمت رشته‌ای → جدول رندر می‌شود، نه پنل خطا', (tester) async {
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _FakeAdapter();

      await _pumpPage(tester, const ExamManagementDesktopView());

      expect(tester.takeException(), isNull);
      expect(find.textContaining('TypeError'), findsNothing);
      expect(find.text('آزمون شخصیت نئو'), findsWidgets);
      expect(find.text('رایگان'), findsNothing);
    });
  });

  group('صفحهٔ نتایج آزمون‌ها — کلیک → گزارش کامل', () {
    testWidgets('کلیک ردیف، PersonalityTestResultView را باز می‌کند', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final adapter = _FakeAdapter();
      ApiClient().dio.httpClientAdapter = adapter;

      await _pumpPage(tester, const ExamResultManagementDesktopView());
      expect(find.text('علیرضا نادری'), findsWidgets);

      await tester.tap(find.text('علیرضا نادری').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(PersonalityTestResultView), findsOneWidget);
      // شل دیالوگ از کیت ادمین است (KitModal) — هدر/فوتر اختصاصی دست‌ساز نه.
      final dialog = find.byType(KitModal);
      expect(dialog, findsOneWidget);
      expect(find.text('گزارش تحلیلی آزمون نئو (NEO)'), findsOneWidget);
      // فوتر کیت: بستن + خروجی PDF (دکمهٔ نارنجی داخل بدنه حذف شده است).
      expect(
        find.descendant(of: dialog, matching: find.text('بستن')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('دریافت خروجی PDF')),
        findsOneWidget,
      );
      // کارت‌های خلاصه از دادهٔ واقعی نتیجه — بدون عدد ثابت ساختگی.
      expect(
        find.descendant(of: dialog, matching: find.text('تفسیرشده')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('آزمون شخصیت نئو')),
        findsWidgets,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('پاسخ‌های ثبت‌شده')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('۲')),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
      expect(
        adapter.captured.map((o) => o.path),
        contains('/api/personality-tests/results/7/'),
      );
    });

    testWidgets('فقط دکمهٔ چشم در عملیات — دکمهٔ لیست پاسخ‌ها حذف شده', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _FakeAdapter();

      await _pumpPage(tester, const ExamResultManagementDesktopView());
      expect(find.byIcon(IconsaxPlusLinear.eye), findsWidgets);
      expect(find.byIcon(Icons.list_alt_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('شل دیالوگ گزارش نتیجه — کیت ادمین', () {
    testWidgets('موبایل: شیت کیت به‌جای KitModal، همان هدر و فوتر', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(820, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _FakeAdapter();

      await _pumpPage(
        tester,
        _OpenerPage(testType: 'NEO', data: Map.from(_neoDetailJson)),
      );
      await tester.tap(find.text('باز کردن گزارش'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // زیر breakpoint دسکتاپ شیت موبایل می‌آید؛ KitModal فقط دسکتاپ است.
      expect(find.byType(KitModal), findsNothing);
      expect(find.text('گزارش تحلیلی آزمون نئو (NEO)'), findsOneWidget);
      expect(find.text('بستن'), findsOneWidget);
      expect(find.text('دریافت خروجی PDF'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PMC: فوتر دکمهٔ PDF ندارد (بدنهٔ PMC خروجی PDF ندارد)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _FakeAdapter();

      await _pumpPage(
        tester,
        _OpenerPage(testType: 'PMC', data: Map.from(_pmcDetailJson)),
      );
      await tester.tap(find.text('باز کردن گزارش'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final dialog = find.byType(KitModal);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('بستن')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('دریافت خروجی PDF')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('گزارش کتل — نام فارسی، بخش‌های کروشه‌ای و رادار', () {
    Future<void> openReport(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _CattellAdapter();

      await _pumpPage(
        tester,
        _OpenerPage(testType: 'CATTELL', data: Map.from(_cattellDetailJson)),
      );
      await tester.tap(find.text('باز کردن گزارش'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PersonalityTestResultView), findsOneWidget);
    }

    Future<void> openTab(WidgetTester tester, String label) async {
      await tester.tap(find.text(label).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('هیچ کدِ لاتینِ بی‌معنی در گزارش نیست (فهرست مطالب + عوامل)', (
      tester,
    ) async {
      await openReport(tester);
      await openTab(tester, 'تحلیل تفصیلی');

      expect(find.text('فهرست مطالب'), findsOneWidget);
      // نام‌ها از رجستریِ سرور می‌آیند، نه از `name` خامِ کدمانندِ داده.
      expect(find.text('پایداری هیجانی'), findsWidgets);
      expect(find.text('سلطه‌گری'), findsWidgets);
      // شاخصی که رجستری نمی‌شناسد: برچسبِ بی‌طرف، نه «Q (Q)» و نه نامِ ساختگی.
      expect(find.text('شاخص بدون تعریف'), findsWidgets);
      expect(_latinFactorCodes(tester), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'عنوان‌های [کروشه‌ای] کارتِ بخش می‌شوند و به فهرست مطالب می‌آیند',
      (tester) async {
        await openReport(tester);
        await openTab(tester, 'تحلیل تفصیلی');

        // خودِ کروشه‌ها نباید روی صفحه بیفتد...
        expect(_bracketedTexts(tester), isEmpty);
        // ...بلکه هر عنوان یک بخشِ مستقل با متنِ خودش باشد.
        expect(find.text('تحلیل هسته شخصیت و تعامل عوامل'), findsWidgets);
        expect(
          find.text('تعامل عواملِ اصلی، الگوی رفتاری منسجمی می‌سازد.'),
          findsOneWidget,
        );
        expect(find.text('بررسی الگوهای رفتاری و اجتماعی'), findsWidgets);
        expect(
          find.text('در گروه‌ها نقش فعالی بر عهده می‌گیرد.'),
          findsOneWidget,
        );
        // پاراگراف بی‌عنوانِ اول همان کارت «تحلیل جامع هوشمند» را می‌گیرد.
        expect(find.text('تحلیل جامع هوشمند'), findsWidgets);
        // دو بخشِ تازه در فهرست مطالبِ کنارِ صفحه.
        expect(find.text('فهرست مطالب'), findsOneWidget);
        expect(_latinFactorCodes(tester), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('تب نمودارها رادار را هم رسم می‌کند', (tester) async {
      await openReport(tester);
      await openTab(tester, 'نمودارها');

      expect(find.text('نمودار تحلیلی شاخص‌ها'), findsOneWidget);
      expect(find.byType(RadarChart), findsOneWidget);
      expect(find.text('تصویر کلی شاخص‌ها'), findsOneWidget);
      // خطِ مرجع فقط میانهٔ همان مقیاس است (استن ۵٫۵) — نه میانگینِ نساخته.
      expect(find.text('میانهٔ مقیاس (استن ۵٫۵)'), findsOneWidget);
      expect(find.text('شاخص شما'), findsOneWidget);
      // محورهای نمودار خطی هم نامِ فارسی دارند، نه تک‌حرف.
      expect(_latinFactorCodes(tester), isEmpty);
      expect(tester.takeException(), isNull);
    });

    test('parseAiReportSections کروشه را به عنوان و بدنه تقسیم می‌کند', () {
      final sections = parseAiReportSections(_cattellAiOverall);
      expect(sections.length, 3);
      expect(sections.first.isUntitled, isTrue);
      expect(sections[1].title, 'تحلیل هسته شخصیت و تعامل عوامل');
      expect(
        sections[1].body,
        'تعامل عواملِ اصلی، الگوی رفتاری منسجمی می‌سازد.',
      );
      expect(sections[2].title, 'بررسی الگوهای رفتاری و اجتماعی');
      // شماره و ستارهٔ مارک‌داون از عنوان پاک می‌شوند.
      final numbered = parseAiReportSections('**۲. نشانه‌های رفتاری**\nمتن');
      expect(numbered.single.title, 'نشانه‌های رفتاری');
      expect(numbered.single.body, 'متن');
      // متنِ بدون کروشه: یک بخشِ بی‌عنوان، همان‌طور که قبلاً نمایش داده می‌شد.
      final plain = parseAiReportSections('فقط یک پاراگراف تحلیل.');
      expect(plain.length, 1);
      expect(plain.single.isUntitled, isTrue);
    });

    test('کدِ لاتینِ تحلیلِ قدیمی با نامِ همان رجستری نوشته می‌شود', () {
      const labels = {
        'C': {'name': 'پایداری هیجانی'},
        'A': {'name': 'مردم‌آزی'},
      };
      expect(
        humanizeFactorCodes(
          'ثبات هیجانی (C=8) در کنار مردم‌آزی (A: 9).',
          labels,
        ),
        'ثبات هیجانی (پایداری هیجانی: 8) در کنار مردم‌آزی (مردم‌آزی: 9).',
      );
    });

    test('کلیدِ بی‌رجستری دست‌نخورده می‌ماند — فرانت نامی نمی‌سازد', () {
      const labels = {
        'C': {'name': 'پایداری هیجانی'},
      };
      // «W» در 16PF نیست؛ پس نامی برایش نمی‌سازیم و متن را عوض نمی‌کنیم.
      expect(humanizeFactorCodes('اضطراب (W=9)', labels), 'اضطراب (W=9)');
      // واژهٔ لاتینِ بی‌نمره شاخص نیست
      expect(
        humanizeFactorCodes('مقیاس (MBTI) و بهرهٔ هوش (IQ)', labels),
        'مقیاس (MBTI) و بهرهٔ هوش (IQ)',
      );
      // رجستریِ خالی (پاسخِ سرور نرسیده) هم نباید متن را دست بزند
      expect(humanizeFactorCodes('(C=8)', const {}), '(C=8)');
    });

    testWidgets('تحلیلِ قدیمیِ سرِ صفحه با کدِ نمره، خوانا نمایش داده می‌شود', (
      tester,
    ) async {
      final legacy = Map<String, dynamic>.from(_cattellDetailJson)
        ..['interpretation'] =
            '[هستهٔ شخصیت]\n'
            'ثبات هیجانی (C=8) و مردم‌آزی (A=9) گزارش شده است.';
      tester.view.physicalSize = const Size(1536, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = _DetailAdapter(legacy);

      await _pumpPage(
        tester,
        _OpenerPage(testType: 'CATTELL', data: Map.from(legacy)),
      );
      await tester.tap(find.text('باز کردن گزارش'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('تحلیل تفصیلی').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('(پایداری هیجانی: 8)'), findsWidgets);
      // نمره‌ای که کدش در رجستری است، دیگر حرفِ لاتینِ بی‌معنی نیست.
      expect(_latinFactorCodes(tester), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('گزارش روی موبایل — دیالوگ پیکسل اورفلو نمی‌دهد', () {
    late Size screenSize;

    Future<void> openOnPhone(
      WidgetTester tester,
      String testType,
      Map<String, dynamic> data,
      HttpClientAdapter adapter, {
      Size size = const Size(390, 844),
    }) async {
      // یک گوشیِ واقعی، نه ۸۲۰px که هنوز «دسکتاپِ باریک» است.
      screenSize = size;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      ApiClient().dio.httpClientAdapter = adapter;

      await _pumpPage(
        tester,
        _OpenerPage(testType: testType, data: Map.from(data)),
      );
      await tester.tap(find.text('باز کردن گزارش'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PersonalityTestResultView), findsOneWidget);
    }

    /// تب را باز می‌کند و تا تهٔ بدنه پایین می‌رود؛ اورفلو معمولاً فقط در
    /// ارتفاع/عرضِ کمِ پایینِ صفحه دیده می‌شود.
    Future<void> visitTab(WidgetTester tester, String label) async {
      final tab = find.widgetWithText(Tab, label);
      expect(tab, findsOneWidget, reason: 'تب «$label»');
      // نوارِ تب روی موبایل افقی اسکرول می‌شود؛ اول دیده می‌شود بعد لمس.
      await tester.ensureVisible(tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final swipeFrom = Offset(screenSize.width / 2, screenSize.height * 0.72);
      final swipeBy = Offset(0, -screenSize.height * 0.5);
      for (var i = 0; i < 10; i++) {
        await tester.dragFrom(swipeFrom, swipeBy);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(tester.takeException(), isNull, reason: 'تب «$label»');
    }

    Future<void> openCattellOnPhone(WidgetTester tester, {Size? size}) =>
        openOnPhone(
          tester,
          'CATTELL',
          _cattellDetailJson,
          _DetailAdapter(_cattellDetailJson),
          size: size ?? const Size(390, 844),
        );

    testWidgets('هر چهار تب کتل در ۳۹۰×۸۴۴ بدون اورفلو جا می‌شوند', (
      tester,
    ) async {
      await openCattellOnPhone(tester);
      for (final label in [
        'خلاصه نتیجه',
        'نمودارها',
        'تحلیل تفصیلی',
        'پاسخ‌ها',
      ]) {
        await visitTab(tester, label);
      }
    });

    testWidgets('گوشیِ کوچک ۳۲۰×۵۶۸ هم اورفلو نمی‌گیرد', (tester) async {
      await openCattellOnPhone(tester, size: const Size(320, 568));
      for (final label in [
        'خلاصه نتیجه',
        'نمودارها',
        'تحلیل تفصیلی',
        'پاسخ‌ها',
      ]) {
        await visitTab(tester, label);
      }
    });

    testWidgets('نئو: رادارِ دوشاخصی هشدار می‌دهد و نمی‌کَند', (tester) async {
      await openOnPhone(
        tester,
        'NEO',
        _neoDetailJson,
        _DetailAdapter(Map.from(_neoDetailJson)),
      );
      for (final label in [
        'خلاصه نتیجه',
        'نمودارها',
        'تحلیل تفصیلی',
        'پاسخ‌ها',
      ]) {
        await visitTab(tester, label);
      }
    });

    testWidgets('PMC: کارت‌های بخشِ تفسیر در شیتِ موبایل سرریز نمی‌کنند', (
      tester,
    ) async {
      final pmc = Map<String, dynamic>.from(_pmcDetailJson)
        ..['interpretation'] =
            '[تحلیل ویژگی‌های فردی و خودپنداره]\n'
            'پاسخ‌گوی نمونه در حوزهٔ خودپنداره نوسان دارد.\n\n'
            '[جمع‌بندی و توصیه‌های مشاوره‌ای]\n'
            'چند جلسهٔ گفت‌وگوی ساختارمند پیشنهاد می‌شود.';
      await openOnPhone(tester, 'PMC', pmc, _DetailAdapter(pmc));
      // TabBarView تب‌های دور را از درخت بیرون می‌اندازد؛ تبِ تحلیل باید آخر
      // بازدید شود تا محتوایش همان‌جا آزموده شود.
      for (final label in ['خلاصه نتیجه', 'پاسخ‌ها', 'تحلیل تفصیلی']) {
        await visitTab(tester, label);
      }
      // همان قاعدهٔ کتل: کروشه روی صفحه نمی‌افتد، کارتِ بخش می‌شود.
      expect(_bracketedTexts(tester), isEmpty);
      expect(find.text('تحلیل ویژگی‌های فردی و خودپنداره'), findsWidgets);
    });

    testWidgets('فهرستِ مطالب و انتخاب‌گر بخش در موبایل سرریز نمی‌کنند', (
      tester,
    ) async {
      await openCattellOnPhone(tester);
      await visitTab(tester, 'تحلیل تفصیلی');
      // همان محتوایی که روی دسکتاپ تست شده، روی موبایل هم باید کامل باشد.
      expect(find.text('تحلیل هسته شخصیت و تعامل عوامل'), findsWidgets);
      expect(_bracketedTexts(tester), isEmpty);
      expect(_latinFactorCodes(tester), isEmpty);
    });
  });
}
