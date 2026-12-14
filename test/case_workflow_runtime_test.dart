// test/case_workflow_runtime_test.dart
//
// قفل‌های رفتاریِ گردش‌کارِ **زمان اجرا** (اسپک فرانت runtime):
//   • مسیر پرونده از `workflow/case/<id>/current-step/` خوانده می‌شود؛ هیچ
//     ترتیب/عنوان مرحله/نام نقش پرسنلی در فرانت ساخته نمی‌شود
//   • ویژگی خاموش‌شده در گره‌های Stepper اصلاً ظاهر نمی‌شود
//   • تنظیمات (اجازهٔ بالینی/روان‌پزشکی و FULL/SUMMARY) از پاسخ همان پرونده
//   • پیشروی فقط با `advance/` و بعد از آن وضعیت کامل دوباره خوانده می‌شود

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/workflow_stepper.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/matchmaking/services/case_workflow_runtime_service.dart';

// ============================================================
// 🧪 دادهٔ فیک — همان شکل `CaseWorkflowService.get_macro_steps`
// ============================================================

Map<String, dynamic> _macroStep(
  String code,
  String title, {
  required int position,
  required String status,
  bool enabled = true,
  bool isRequired = false,
  bool locked = false,
  bool canAssignRole = false,
  String? roleTitle,
  Map<String, dynamic> settings = const {},
  List<String> internalSteps = const [],
  String? entryStep,
}) => {
  'id': 500 + position,
  'code': code,
  'title': title,
  'position': position,
  'enabled': enabled,
  'required': isRequired,
  'locked': locked,
  'can_assign_role': canAssignRole,
  'role_id': roleTitle == null ? null : 21,
  'role_title': roleTitle,
  'settings': settings,
  'status': status,
  'entry_step': entryStep,
  'internal_steps': internalSteps,
};

/// گردش‌کاری که منشی آن خاموش است، بالینی و روان‌پزشکی از فرم مشاور حذف
/// شده‌اند و نمایش اطلاعات طرف مقابل «خلاصه» است.
Map<String, dynamic> _currentStepPayload() => {
  'case_id': 7,
  'internal_step': 'COUNSELOR_PENDING',
  'internal_step_label': 'در انتظار مشاور',
  'code': 'COUNSELOR',
  'title': 'مشاور',
  'position': 4,
  'role_title': 'مشاور ارشد',
  'settings': const {
    'allow_course': true,
    'allow_test': true,
    'allow_clinical': false,
    'allow_psychiatry': false,
  },
  'steps': [
    _macroStep(
      'REGISTRATION',
      'ثبت‌نام',
      position: 1,
      status: 'COMPLETED',
      isRequired: true,
      locked: true,
      internalSteps: ['DASHBOARD'],
      entryStep: 'DASHBOARD',
    ),
    _macroStep(
      'PROFILE_FORM',
      'تکمیل فرم همسریابی',
      position: 2,
      status: 'COMPLETED',
      isRequired: true,
      locked: true,
      internalSteps: ['FORM_COMPLETED'],
      entryStep: 'FORM_COMPLETED',
    ),
    _macroStep(
      'SECRETARY',
      'منشی / پذیرش',
      position: 3,
      status: 'SKIPPED',
      enabled: false,
      canAssignRole: true,
      internalSteps: ['SECRETARY_PENDING'],
      entryStep: 'SECRETARY_PENDING',
    ),
    _macroStep(
      'COUNSELOR',
      'مشاور',
      position: 4,
      status: 'ACTIVE',
      isRequired: true,
      canAssignRole: true,
      roleTitle: 'مشاور ارشد',
      settings: const {
        'allow_course': true,
        'allow_test': true,
        'allow_clinical': false,
        'allow_psychiatry': false,
      },
      internalSteps: ['COUNSELOR_PENDING', 'COUNSELOR_DONE'],
      entryStep: 'COUNSELOR_PENDING',
    ),
    _macroStep(
      'MATCHMAKING',
      'همسان‌گزینی و معرفی',
      position: 5,
      status: 'PENDING',
      isRequired: true,
      settings: const {'information_display': 'SUMMARY'},
      internalSteps: ['SMART_SEARCH'],
      entryStep: 'SMART_SEARCH',
    ),
    _macroStep(
      'FINAL_RESULT',
      'نتیجه نهایی',
      position: 6,
      status: 'PENDING',
      isRequired: true,
      locked: true,
      internalSteps: ['MARRIED', 'CLOSED', 'CANCELLED'],
      entryStep: 'MARRIED',
    ),
  ],
  'progress': {'completed': 2, 'total': 5},
  'next_step': 'SMART_SEARCH',
  'allowed_steps': ['SMART_SEARCH', 'CLOSED', 'CANCELLED'],
  'actions': [
    {'code': 'view', 'label': 'مشاهده پرونده', 'icon': 'visibility'},
    {'code': 'close_case', 'label': 'بستن پرونده', 'icon': 'close'},
    {
      'code': 'schedule_counselor_session',
      'label': 'زمان‌بندی جلسه مشاور',
      'icon': 'event',
    },
    {
      'code': 'send_to_smart_search',
      'label': 'شروع جستجوی هوشمند',
      'icon': 'search',
    },
  ],
};

CaseWorkflowRuntime _runtime([Map<String, dynamic>? json]) =>
    CaseWorkflowRuntime.fromJson(json ?? _currentStepPayload());

// ============================================================
// 🔌 آداپتور Dio — مسیرها و بدنه‌ها را ضبط می‌کند
// ============================================================

class _Call {
  _Call(this.method, this.path, this.query, this.body);
  final String method;
  final String path;
  final Map<String, dynamic> query;
  final Map<String, dynamic>? body;
}

class _RuntimeAdapter implements HttpClientAdapter {
  final List<_Call> calls = [];

  /// اگر ست شود، پاسخ `advance/` این پیام فارسی را می‌گیرد.
  String? failAdvance;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    final data = o.data;
    calls.add(
      _Call(
        o.method,
        o.path,
        Map<String, dynamic>.from(o.queryParameters),
        data is Map ? Map<String, dynamic>.from(data) : null,
      ),
    );
    if (o.method == 'POST' && failAdvance != null) {
      final message = failAdvance!;
      failAdvance = null;
      return _json({
        'success': false,
        'status_code': 400,
        'message': message,
      }, 400);
    }
    return _json({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': _currentStepPayload(),
    }, 200);
  }

  ResponseBody _json(Object body, int status) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

Future<void> _pumpStepper(
  WidgetTester tester,
  CaseWorkflowRuntime r, {
  String? terminalLabel,
}) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(

      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: WorkflowStepper(runtime: r, terminalLabel: terminalLabel),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // ------------------------------------------------------ مدل مسیر پرونده
  group('CaseWorkflowRuntime', () {
    test('مسیر فقط ویژگی‌های فعالِ همین پرونده است', () {
      final r = _runtime();
      expect(
        r.pathSteps.map((s) => s.code),
        ['REGISTRATION', 'PROFILE_FORM', 'COUNSELOR', 'MATCHMAKING', 'FINAL_RESULT'],
      );
      // منشی خاموش → نه در گره‌ها، نه در دسترسی
      expect(r.has('SECRETARY'), isFalse);
      expect(r.has('COUNSELOR'), isTrue);
    });

    test('وضعیت جاری و نقش مسئول از همان پاسخ می‌آید', () {
      final r = _runtime();
      expect(r.currentStep?.code, 'COUNSELOR');
      expect(r.currentRoleTitle, 'مشاور ارشد');
      expect(r.currentTitle, 'مشاور');
      expect(r.stepForInternalStep?.code, 'COUNSELOR');
      expect(r.completed, 2);
      expect(r.total, 5);
      expect(r.nextStep, 'SMART_SEARCH');
    });

    test('تنظیمات مشاور همان کلیدهای بک‌اند را می‌خواند', () {
      final step = _runtime().stepByCode('COUNSELOR')!;
      expect(step.boolSetting('allow_clinical'), isFalse);
      expect(step.boolSetting('allow_psychiatry'), isFalse);
      expect(step.boolSetting('allow_course'), isTrue);
      // کلیدِ اعلام‌نشده حدس زده نمی‌شود
      expect(step.boolSetting('allow_meeting', or: true), isTrue);
    });

    test('پرچم بالینی جدا از is_actor خوانده می‌شود', () {
      final payload = _currentStepPayload();
      final steps = (payload['steps']! as List).cast<Map<String, dynamic>>();
      final counselor = steps.firstWhere((s) => s['code'] == 'COUNSELOR');
      counselor['is_actor'] = true;
      counselor['is_clinical_actor'] = true;

      final step = _runtime(payload).stepByCode('COUNSELOR')!;
      expect(step.isActor, isTrue);
      expect(step.isClinicalActor, isTrue);

      // پاسخ قدیمی بدون کلید → پیش‌فرض false، بدون خطا
      expect(_runtime().stepByCode('COUNSELOR')!.isClinicalActor, isFalse);
    });

    test('نمایش خلاصه از تنظیمات MATCHMAKING همین پرونده است', () {
      expect(_runtime().showsFullInformation, isFalse);
      final full = _currentStepPayload();
      (full['steps']! as List).cast<Map<String, dynamic>>().firstWhere(
        (s) => s['code'] == 'MATCHMAKING',
      )['settings'] = {'information_display': 'FULL'};
      expect(_runtime(full).showsFullInformation, isTrue);
    });

    test('اقدامی که بک‌اند نگفته نیست؛ حتی اگر مرحلهٔ قبل باشد', () {
      final r = _runtime();
      expect(r.can('send_to_smart_search'), isTrue);
      // ارجاع بالینی با allow_clinical=false از فهرست حذف شده است
      expect(r.can('send_to_clinical'), isFalse);
      expect(r.action('schedule_counselor_session')?.label, 'زمان‌بندی جلسه مشاور');
    });

    test('پروندهٔ خارج از مسیر، برچسب پایانی خود بک‌اند را دارد', () {
      final closed = _currentStepPayload();
      closed['internal_step'] = 'CLOSED';
      closed['internal_step_label'] = 'بسته شده';
      final r = _runtime(closed);
      expect(r.stepForInternalStep?.code, 'FINAL_RESULT');
      expect(r.currentStep?.code, 'COUNSELOR');
    });

    test('پاسخ پیشرویِ ناقص مسیر را نمی‌سوزاند', () {
      final r = CaseWorkflowRuntime.fromJson({
        'case_id': 7,
        'internal_step': 'SMART_SEARCH',
        'internal_step_label': 'جستجوی هوشمند',
        'steps': [
          _macroStep(
            'MATCHMAKING',
            'همسان‌گزینی و معرفی',
            position: 5,
            status: 'ACTIVE',
            internalSteps: ['SMART_SEARCH'],
          ),
        ],
      });
      expect(r.code, isNull);
      expect(r.roleTitle, isNull);
      expect(r.currentStep?.code, 'MATCHMAKING');
      expect(r.actions, isEmpty);
    });
  });

  // ------------------------------------------------------ سرویس
  group('CaseWorkflowRuntimeService', () {
    test('current-step با دامنهٔ درخواست خوانده می‌شود', () async {
      final adapter = _RuntimeAdapter();
      ApiClient().dio.httpClientAdapter = adapter;
      final r = await CaseWorkflowRuntimeService().currentStep(
        7,
        centerId: 11,
        regionId: -1,
      );
      final call = adapter.calls.single;
      expect(call.method, 'GET');
      expect(call.path, '/matchmaking/workflow/case/7/current-step/');
      expect(call.query, {'center_id': '11', 'region_id': '-1'});
      expect(r.caseId, 7);
      expect(r.pathSteps.length, 5);
    });

    test('advance یک بار پیش می‌رود و بعد وضعیت کامل را دوباره می‌خواند', () async {
      final adapter = _RuntimeAdapter();
      ApiClient().dio.httpClientAdapter = adapter;
      final r = await CaseWorkflowRuntimeService().advance(
        7,
        feature: 'MATCHMAKING',
        note: 'ادامه',
        centerId: 11,
        regionId: -1,
      );
      expect(adapter.calls.map((c) => '${c.method} ${c.path}'), [
        'POST /matchmaking/workflow/case/7/advance/',
        'GET /matchmaking/workflow/case/7/current-step/',
      ]);
      expect(adapter.calls.first.body, {
        'feature': 'MATCHMAKING',
        'note': 'ادامه',
      });
      expect(r.currentStep?.code, 'COUNSELOR');
    });

    test('خطای فارسی advance بیرون می‌آید و current-step دوباره خوانده نمی‌شود',
        () async {
      final adapter = _RuntimeAdapter();
      ApiClient().dio.httpClientAdapter = adapter;
      adapter.failAdvance = 'این پرونده از این مرحله عبور کرده است';
      await expectLater(
        CaseWorkflowRuntimeService().advance(7, centerId: 11, regionId: -1),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('این پرونده از این مرحله عبور کرده است'),
          ),
        ),
      );
      expect(adapter.calls.length, 1);
    });
  });

  // ------------------------------------------------------ Stepper
  group('WorkflowStepper', () {
    testWidgets('گره‌ها از مسیر همین پرونده‌اند، نه از جدول ترتیب قدیمی', (
      tester,
    ) async {
      await _pumpStepper(tester, _runtime());
      expect(find.text('مشاور'), findsOneWidget);
      expect(find.text('همسان‌گزینی و معرفی'), findsOneWidget);
      // منشی خاموش → گره ندارد؛ عناوین hard-code شدهٔ قدیمی هم نباید بیاید
      expect(find.text('منشی / پذیرش'), findsNothing);
      expect(find.text('در انتظار منشی'), findsNothing);
      expect(find.text('انتظار واسط'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('گره فعال عنوان نقشِ همان گردش‌کار را نشان می‌دهد', (
      tester,
    ) async {
      await _pumpStepper(tester, _runtime());
      expect(find.text('مشاور ارشد'), findsOneWidget);
      // هیچ نام پرسنلیِ ثابتی در کار نیست
      expect(find.text('واسط'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('گره پایانی فقط با برچسبی که صدازننده از بک‌اند می‌گیرد', (
      tester,
    ) async {
      final closed = _currentStepPayload();
      closed['internal_step'] = 'CANCELLED';
      closed['internal_step_label'] = 'لغو شده';
      for (final s in (closed['steps']! as List).cast<Map<String, dynamic>>()) {
        if (s['enabled'] == true) s['status'] = 'COMPLETED';
      }
      closed['progress'] = {'completed': 5, 'total': 5};

      // بدون برچسب: فرانت خودش «لغو» را نمی‌شناسد
      await _pumpStepper(tester, _runtime(closed));
      expect(find.byIcon(Icons.flag_rounded), findsNothing);
      expect(find.text('لغو شده'), findsNothing);
      // همهٔ گره‌ها انجام‌شده‌اند → تیک، نه شمارهٔ جایگاه
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(5));

      await _pumpStepper(
        tester,
        _runtime(closed),
        terminalLabel: 'لغو شده',
      );
      expect(find.text('لغو شده'), findsOneWidget);
      expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('جایگاه و وضعیت هر گره از خودِ پاسخ می‌آید', (tester) async {
      await _pumpStepper(tester, _runtime());
      // دو گرهٔ COMPLETED تیک دارند و گرهٔ PENDING شمارهٔ جایگاهش را
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
      expect(find.text('۵'), findsOneWidget);
      expect(find.text('۶'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('بدون مسیر چیزی رندر نمی‌شود', (tester) async {
      await _pumpStepper(
        tester,
        CaseWorkflowRuntime.fromJson({'case_id': 8}),
      );
      expect(find.byIcon(Icons.flag_rounded), findsNothing);
      expect(find.text('ثبت‌نام'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
