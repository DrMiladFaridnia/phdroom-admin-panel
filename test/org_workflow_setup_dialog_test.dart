// test/org_workflow_setup_dialog_test.dart
//
// گردش‌کار اختصاصیِ دیالوگ مرکز و موسسه: «دکمه، نه تیک» + «همه‌چیز با دیالوگ».
//
// قفل‌های رفتاری:
//  ۱) حالت ایجاد هیچ سوییچی ندارد؛ فقط دکمهٔ «انتخاب مراحل گردش‌کار اختصاصی»
//     که دیالوگ را باز می‌کند و دکمه‌های «تغییر مرحله‌ها»/«لغو».
//  ۲) حالت deferred (رکورد هنوز شناسه ندارد): فقط قالب مراحل خوانده می‌شود؛
//     هرگز roles/ خوانده نمی‌شود و هرگز چیزی نوشته نمی‌شود — نتیجه به فرم
//     مرجع برمی‌گردد تا پس از ذخیره، همان دیالوگ با دامنهٔ واقعی باز شود.
//  ۳) حالت واقعی: خواندن نقش‌ها با کانال جدا (نشست = center_id/region_id خودِ
//     کاربر، مقصد = for_*) و ساخت گردش‌کار با مقصد در بدنه.
//  ۴) نقش قالبِ بیرون از دامنه دور ریخته می‌شود؛ در ویرایش نقش موجود حفظ
//     می‌شود. خطای validator دیالوگ را نمی‌بندد و هیچ‌جا در لود گیر نمی‌کنیم.
//  ۵) گاردهای منبع: OrgWorkflowCreateToggle / assignOrgWorkflow /
//     KitToggle(value: value …) / _createDedicatedWorkflow برنگردند.

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_field.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_setup_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

// ============================================================
// 🧪 دادهٔ فیک — همان شکل serializerهای matchmaking/api
// ============================================================

const _optional = 'OPTIONAL';

Map<String, dynamic> _stepRow(
  String code,
  String title, {
  int position = 1,
  bool locked = false,
  bool canAssignRole = false,
  bool enabled = true,
  int? roleId,
  String roleName = '',
  String placement = '',
}) => {
  'position': position,
  'feature_code': code,
  'feature_title': title,
  'placement_type': placement.isNotEmpty
      ? placement
      : (locked ? 'FIXED_START' : _optional),
  'is_locked': locked,
  'is_movable': !locked,
  'can_assign_role': canAssignRole,
  'enabled': enabled,
  'role_id': roleId,
  'role_name': roleName,
  'settings': const <String, dynamic>{},
  'settings_schema': const <dynamic>[],
};

Map<String, dynamic> _workflowJson({
  int id = 1,
  String title = 'گردش‌کار مدیریت کل',
  int centerId = -1,
  int regionId = 0,
  required List<Map<String, dynamic>> steps,
}) => {
  'id': id,
  'title': title,
  'center_id': centerId,
  'region_id': regionId,
  'scope_label': 'مدیریت کل',
  'is_active': true,
  'is_global': centerId == -1 && regionId == 0,
  'is_region_scoped': false,
  'is_center_scoped': centerId > 0,
  'step_count': steps.length,
  'in_use': false,
  'replaced': false,
  'steps': steps,
};

/// مراحل قالب (گردش‌کار فعال مدیریت کل): دو مرحلهٔ اختیاریِ فعال با امکان
/// نقش، یک مرحلهٔ اختیاری خاموش که نقشِ دامنهٔ دیگر روی آن مانده است.
List<Map<String, dynamic>> _templateSteps() => [
  _stepRow('REGISTRATION', 'ثبت‌نام', position: 1, locked: true),
  _stepRow('SECRETARY', 'منشی / پذیرش', position: 2, canAssignRole: true),
  _stepRow('COUNSELOR', 'مشاور', position: 3, canAssignRole: true),
  _stepRow(
    'MEDIATOR',
    'واسط',
    position: 4,
    canAssignRole: true,
    enabled: false,
    roleId: 99,
    roleName: 'نقشِ دامنهٔ دیگر',
  ),
  _stepRow(
    'FINAL_RESULT',
    'نتیجهٔ نهایی',
    position: 5,
    locked: true,
    placement: 'FIXED_END',
  ),
];

/// رجیستری ویژگی‌ها، آن‌طور که `workflow/features/` برمی‌گرداند (کلیدهای
/// `WorkflowFeatureModel` با کلیدهای مرحله فرق دارد).
List<Map<String, dynamic>> _featureRows() => [
  _featureRow('REGISTRATION', 'ثبت‌نام', position: 1, locked: true),
  _featureRow('SECRETARY', 'منشی / پذیرش', position: 2, canAssignRole: true),
  _featureRow('COUNSELOR', 'مشاور', position: 3, canAssignRole: true),
  _featureRow('MEDIATOR', 'واسط', position: 4, canAssignRole: true),
  _featureRow(
    'FINAL_RESULT',
    'نتیجهٔ نهایی',
    position: 5,
    locked: true,
    placement: 'FIXED_END',
  ),
];

Map<String, dynamic> _featureRow(
  String code,
  String title, {
  int position = 1,
  bool locked = false,
  bool canAssignRole = false,
  String placement = '',
}) {
  final type = placement.isNotEmpty
      ? placement
      : (locked ? 'FIXED_START' : _optional);
  return {
    'id': position,
    'code': code,
    'title': title,
    'placement_type': type,
    'placement_label': type,
    'can_assign_role': canAssignRole,
    'default_position': position,
    'is_active': true,
    // قاعدهٔ بک‌اند: قفل = هر جایگاه غیر از OPTIONAL
    'is_locked': type != _optional,
    'is_movable': type == _optional || type == 'REQUIRED',
    'mandatory': false,
    'settings_schema': const <dynamic>[],
    'default_settings': const <String, dynamic>{},
  };
}

const _roleRow = {'id': 5, 'name': 'منشی مرکز ۱۰۱', 'code': 'SEC101'};

// ============================================================
// 🛠 هارنس
// ============================================================

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

/// یک درخواستِ ثبت‌شده توسط آداپتر تست (نام عمومی، چون متغیر سراسریِ تست به
/// این نوع بیان می‌شود).
class RequestedRow {
  RequestedRow(this.method, this.path, this.query, this.body);

  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, dynamic>? body;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.reply, this.sink);

  final ResponseBody Function(RequestOptions options) reply;
  final List<RequestedRow> sink;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, dynamic>? body;
    if (requestStream != null) {
      final bytes = <int>[];
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
      if (bytes.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is Map<String, dynamic>) body = decoded;
      }
    }
    sink.add(
      RequestedRow(
        options.method,
        options.path,
        options.uri.queryParameters,
        body,
      ),
    );
    return reply(options);
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'status_code': 200, 'data': data}),
  200,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

ResponseBody _fail(int status, String message) => ResponseBody.fromString(
  jsonEncode({
    'success': false,
    'status_code': status,
    'message': message,
    'errors': null,
  }),
  status,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

/// منبع دیالوگ با فاصله‌های خط‌چین حذف‌شده — گاردها به indent وابسته نمانند.
String _flat(String source) => source.replaceAll(RegExp(r'\s+'), ' ');

/// ردیف یک مرحله (عنوان ویژگی) — برای یافتن سوییچ/درراپِ همان مرحله.
Finder _row(String featureTitle) => find.ancestor(
  of: find.text(featureTitle),
  matching: find.byType(Row),
);

Finder _toggleOf(String featureTitle) => find
    .descendant(
      of: _row(featureTitle),
      matching: find.byType(KitToggle),
    )
    .first;

/// درراپ‌های نقش به ترتیبِ مرحله‌های فعالِ قابل-انتخاب-نقش ساخته می‌شوند؛
/// ردیفِ عنوان و ردیفِ نقش خواهرند (نه parent/child) پس با index نشانه می‌رویم.
Finder _roleDropdown(int index) => find.byType(AdminDropdown<int>).at(index);

/// بدنهٔ `_buildWorkflowField()` یک دیالوگ سازمان (تا شروع `_pickWorkflowPlan`)
/// — گاردِ بخش گردش‌کار، بی‌دخالت سوییچ‌های وضعیتِ خودِ فرم.
String _workflowBuilder(String path) {
  final src = File(path).readAsStringSync();
  final start = src.indexOf('Widget _buildWorkflowField()');
  expect(start, greaterThan(0), reason: '$path باید _buildWorkflowField داشته باشد');
  final next = src.indexOf('Future<void> _pickWorkflowPlan(', start);
  return _flat(src.substring(start, next > start ? next : src.length));
}

Map<String, dynamic> _stepFor(Map<String, dynamic>? body, String code) {
  final rows = <Map<String, dynamic>>[
    for (final s in ((body?['steps'] is List ? body!['steps'] : const []) as List))
      if (s is Map<String, dynamic>) s,
  ];
  final hit = rows.where((s) => s['feature'] == code).toList();
  expect(hit, hasLength(1), reason: 'مرحلهٔ $code باید دقیقاً یک‌بار فرستده شود');
  return hit.single;
}

late List<RequestedRow> sent;
OrgWorkflowSetupResult? lastResult;

void serve(ResponseBody Function(RequestOptions o) reply) {
  ApiClient().dio.httpClientAdapter = _FakeAdapter(reply, sent);
}

/// سرویس پیش‌فرض: قالب از global/، نقش‌ها از roles/، نوشتن موفق.
void serveDefault({
  bool globalForbidden = false,
  List<dynamic> roles = const [_roleRow],
  String? writeError,
}) {
  serve((o) {
    final p = o.path;
    if (p.endsWith('/global/')) {
      return globalForbidden
          ? _fail(403, 'اجازهٔ مشاهدهٔ گردش‌کار مدیریت کل را ندارید.')
          : _ok(_workflowJson(steps: _templateSteps()));
    }
    if (p.endsWith('/features/')) return _ok(_featureRows());
    if (p.endsWith('/roles/')) return _ok(roles);
    if (writeError != null) return _fail(400, writeError);
    if (p.endsWith('/create/')) {
      return _ok(
        _workflowJson(id: 61, centerId: 101, regionId: -1, steps: _templateSteps()),
      );
    }
    return _ok(_workflowJson(id: 77, centerId: 101, regionId: -1, steps: _templateSteps()));
  });
}

Future<void> _pumpHost(
  WidgetTester tester, {
  required bool deferred,
  required int centerId,
  required int regionId,
  int requesterCenterId = -1,
  int requesterRegionId = 7,
  String entityLabel = 'مرکز',
  WorkflowModel? existing,
  List<OrgWorkflowStepPlan>? initialSteps,
}) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => CenterProvider()
            ..setCenter(centerId: 11, regionId: -1),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  lastResult = await showOrgWorkflowSetupDialog(
                    context,
                    deferred: deferred,
                    centerId: centerId,
                    regionId: regionId,
                    requesterCenterId: requesterCenterId,
                    requesterRegionId: requesterRegionId,
                    entityLabel: entityLabel,
                    workflowTitle: 'گردش‌کار آزمایش',
                    existing: existing,
                    initialSteps: initialSteps,
                  );
                },
                child: const Text('باز کردن دیالوگ'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('باز کردن دیالوگ'));
  await tester.pumpAndSettle();
}

/// میزبان دیالوگ، آن‌طور که فرم مرکز/موسسه باز می‌کند.
Future<void> openSetupDialog(
  WidgetTester tester, {
  required bool deferred,
  required int centerId,
  required int regionId,
  int requesterCenterId = -1,
  int requesterRegionId = 7,
  String entityLabel = 'مرکز',
  WorkflowModel? existing,
  List<OrgWorkflowStepPlan>? initialSteps,
  bool globalForbidden = false,
  List<dynamic> roles = const [_roleRow],
  String? writeError,
}) async {
  serveDefault(
    globalForbidden: globalForbidden,
    roles: roles,
    writeError: writeError,
  );
  await _pumpHost(
    tester,
    deferred: deferred,
    centerId: centerId,
    regionId: regionId,
    requesterCenterId: requesterCenterId,
    requesterRegionId: requesterRegionId,
    entityLabel: entityLabel,
    existing: existing,
    initialSteps: initialSteps,
  );
}

/// متن دکمهٔ اصلیِ فوتر (عنوان دیالوگ هم‌متن آن می‌شود، مثلاً «ایجاد
/// گردش‌کار اختصاصی»؛ پس باید داخل AdminPrimaryButton هدف بگیریم).
Future<void> pressPrimary(WidgetTester tester, String label) async {
  final button = find.descendant(
    of: find.byType(AdminPrimaryButton),
    matching: find.text(label),
  );
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> toggleStep(WidgetTester tester, String title) async {
  final toggle = _toggleOf(title);
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

Future<void> chooseRole(
  WidgetTester tester, {
  required int index,
  required String roleName,
}) async {
  final dropdown = _roleDropdown(index);
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(roleName).last);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadVazirmatn);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    sent = <RequestedRow>[];
    lastResult = null;
  });

  // ============================================================
  // ۱) حالت ایجاد: دکمه، نه تیک
  // ============================================================

  group('حالت ایجاد: دکمه، نه تیک', () {
    Future<void> pumpCreateField(
      WidgetTester tester, {
      required List<OrgWorkflowStepPlan>? plan,
      required VoidCallback onPick,
      required VoidCallback onClear,
    }) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 520,
                  child: OrgWorkflowCreateField(
                    entityLabel: 'موسسه',
                    plan: plan,
                    onPick: onPick,
                    onClear: onClear,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('بی‌انتخاب: برچسب بخش + دکمه — و هیچ سوییچی روی صحنه نیست', (
      tester,
    ) async {
      var picks = 0;
      await pumpCreateField(
        tester,
        plan: null,
        onPick: () => picks++,
        onClear: () {},
      );
      expect(find.text('گردش‌کار موسسه'), findsOneWidget);
      expect(find.text('انتخاب مراحل گردش‌کار اختصاصی'), findsOneWidget);
      expect(find.byType(OrgActionButton), findsOneWidget);
      // درخواست کاربر: تیک/چک‌باکس نه، دکمه بله
      expect(find.byType(KitToggle), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(Switch), findsNothing);

      await tester.tap(find.text('انتخاب مراحل گردش‌کار اختصاصی'));
      await tester.pumpAndSettle();
      expect(picks, 1);
    });

    testWidgets('با انتخاب قبلی: خلاصه + «تغییر مرحله‌ها» + «لغو» — باز هم بی‌تیک', (
      tester,
    ) async {
      var picks = 0;
      var clears = 0;
      await pumpCreateField(
        tester,
        plan: const [
          OrgWorkflowStepPlan(
            featureCode: 'REGISTRATION',
            featureTitle: 'ثبت‌نام',
            enabled: true,
          ),
          OrgWorkflowStepPlan(
            featureCode: 'MEDIATOR',
            featureTitle: 'واسط',
            enabled: false,
          ),
        ],
        onPick: () => picks++,
        onClear: () => clears++,
      );
      expect(
        find.text('گردش‌کار اختصاصی: ${DialogKit.fa(2)} مرحله'),
        findsOneWidget,
      );
      expect(find.textContaining('۱ مرحله خاموش: واسط'), findsOneWidget);
      expect(find.byType(KitToggle), findsNothing);

      await tester.tap(find.text('تغییر مرحله‌ها'));
      await tester.tap(find.text('لغو گردش‌کار اختصاصی'));
      await tester.pumpAndSettle();
      expect(picks, 1);
      expect(clears, 1);
    });
  });

  // ============================================================
  // ۲) دیالوگ مراحل در حالت deferred (پیش از ذخیرهٔ رکورد)
  // ============================================================

  group('دیالوگ مراحل در حالت deferred', () {
    testWidgets('فقط قالب خوانده می‌شود؛ نه نقش‌ها و نه هیچ نوشتنی', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: true, centerId: -1, regionId: 0);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('ثبت‌نام'), findsOneWidget);
      expect(find.textContaining('نقش مسئول پس از ذخیره'), findsOneWidget);
      // قفل‌شده‌ها برچسب «اجباری» می‌گیرند، نه سوییچ؛ سه مرحلهٔ اختیاری سوییچ دارند
      expect(find.text('اجباری'), findsNWidgets(2));
      expect(find.byType(KitToggle), findsNWidgets(3));
      expect(
        find.descendant(of: _row('ثبت‌نام'), matching: find.byType(KitToggle)),
        findsNothing,
      );
      // دامنه هنوز وجود ندارد → درراپ نقش رندر نمی‌شود
      expect(find.byType(AdminDropdown<int>), findsNothing);

      final reads = sent.where((r) => r.method == 'GET').toList();
      expect(reads, hasLength(1));
      expect(reads.single.path, endsWith('/matchmaking/workflow/global/'));
      // کانال نشست = خودِ کاربر؛ مقصد در این حالت فرستاده نمی‌شود
      expect(reads.single.query['center_id'], '-1');
      expect(reads.single.query['region_id'], '7');
      expect(reads.single.query.containsKey('for_center_id'), isFalse);
      expect(sent.where((r) => r.path.endsWith('/roles/')), isEmpty);
      expect(sent.where((r) => r.method != 'GET'), isEmpty);
    });

    testWidgets('ثبت مراحل: فقط نتیجه برمی‌گردد، سرور دست‌نخورده می‌ماند', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: true, centerId: -1, regionId: 0);
      await pressPrimary(tester, 'ثبت مراحل');

      expect(lastResult, isNotNull);
      expect(lastResult!.saved, isFalse);
      expect(
        lastResult!.steps.map((s) => s.featureCode).toList(),
        ['REGISTRATION', 'SECRETARY', 'COUNSELOR', 'MEDIATOR', 'FINAL_RESULT'],
      );
      // نقشِ دامنهٔ دیگر (قالب) هرگز به فرم مرجع راه نمی‌یابد
      expect(lastResult!.steps.every((s) => s.roleId == null), isTrue);
      expect(sent.where((r) => r.method != 'GET'), isEmpty);
    });

    testWidgets('خاموش‌کردن مرحلهٔ اختیاری در نتیجه می‌نشیند؛ قفل‌شده خاموش نمی‌شود', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: true, centerId: -1, regionId: 0);
      await toggleStep(tester, 'منشی / پذیرش');
      await pressPrimary(tester, 'ثبت مراحل');

      final byCode = {for (final s in lastResult!.steps) s.featureCode: s};
      expect(byCode['SECRETARY']!.enabled, isFalse);
      expect(byCode['REGISTRATION']!.enabled, isTrue);
      expect(byCode['FINAL_RESULT']!.enabled, isTrue);
      // هیچ نوشتنی در سرور انجام نشده — فقط انتخاب به فرم مرجع برمی‌گردد
      expect(sent.where((r) => r.method != 'GET'), isEmpty);
    });

    testWidgets('انتخاب قبلی کاربر هنگام دوباره‌بازکردن دیالوگ حفظ می‌شود', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: true,
        centerId: -1,
        regionId: 0,
        initialSteps: const [
          OrgWorkflowStepPlan(
            featureCode: 'MEDIATOR',
            featureTitle: 'واسط',
            enabled: true,
          ),
          OrgWorkflowStepPlan(
            featureCode: 'SECRETARY',
            featureTitle: 'منشی / پذیرش',
            enabled: false,
          ),
        ],
      );
      await pressPrimary(tester, 'ثبت مراحل');

      final byCode = {for (final s in lastResult!.steps) s.featureCode: s};
      // MEDIATOR در قالب خاموش بود؛ انتخاب تازه فعالش می‌کند
      expect(byCode['MEDIATOR']!.enabled, isTrue);
      expect(byCode['SECRETARY']!.enabled, isFalse);
    });

    testWidgets('۴۰۳ روی global/ به رجیستری ویژگی‌ها می‌افتد (بی‌گیرکردن)', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: true,
        centerId: -1,
        regionId: 0,
        globalForbidden: true,
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('منشی / پذیرش'), findsOneWidget);
      expect(
        sent.map((r) => r.path),
        containsAllInOrder([
          endsWith('/matchmaking/workflow/global/'),
          endsWith('/matchmaking/workflow/features/'),
        ]),
      );
    });
  });

  // ============================================================
  // ۳) دیالوگ واقعی: نقش هر مرحله + نوشتن در دامنهٔ مقصد
  // ============================================================

  group('دیالوگ نقش مراحل (دامنهٔ واقعی)', () {
    testWidgets('خواندن نقش‌ها: نشست = کاربر، مقصد = for_* (کانال جدا)', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: false, centerId: 101, regionId: -1);

      final rolesCall = sent.firstWhere((r) => r.path.endsWith('/roles/'));
      expect(rolesCall.query['center_id'], '-1');
      expect(rolesCall.query['region_id'], '7');
      expect(rolesCall.query['for_center_id'], '101');
      expect(rolesCall.query['for_region_id'], '-1');
      // دو مرحلهٔ اختیاریِ فعال → دو درراپ + دو دکمهٔ ایجاد نقش
      expect(find.byType(AdminDropdown<int>), findsNWidgets(2));
      expect(find.byTooltip('ایجاد نقش تازه در همین دامنه'), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // نقشِ همین دامنه در dropdown همان مرحله نمایش داده می‌شود
      await chooseRole(tester, index: 0, roleName: 'منشی مرکز ۱۰۱');
      expect(find.text('منشی مرکز ۱۰۱'), findsOneWidget);
    });

    testWidgets('موسسه: مقصد با for_region_id می‌رود و متن‌ها مال موسسه است', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: false,
        centerId: -1,
        regionId: 7,
        entityLabel: 'موسسه',
      );
      final rolesCall = sent.firstWhere((r) => r.path.endsWith('/roles/'));
      expect(rolesCall.query['for_center_id'], '-1');
      expect(rolesCall.query['for_region_id'], '7');
      expect(
        find.text('نقش مسئول هر مرحله را از نقش‌های همین موسسه انتخاب کنید'),
        findsOneWidget,
      );
    });

    testWidgets('نقشِ قالبِ بیرون از دامنه هرگز پیش‌انتخاب نمی‌شود', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: false, centerId: 101, regionId: -1);
      expect(find.text('— بدون نقش (پیش‌فرض سامانه) —'), findsNWidgets(2));
      expect(find.text('نقشِ دامنهٔ دیگر'), findsNothing);
    });

    testWidgets('ثبت: create/ با مقصد در بدنه، نشست در کوئری و role_id انتخابی', (
      tester,
    ) async {
      await openSetupDialog(tester, deferred: false, centerId: 101, regionId: -1);
      await chooseRole(tester, index: 0, roleName: 'منشی مرکز ۱۰۱');
      await pressPrimary(tester, 'ایجاد گردش‌کار اختصاصی');

      final write = sent.lastWhere((r) => r.method == 'POST');
      expect(write.path, endsWith('/matchmaking/workflow/create/'));
      expect(write.query['center_id'], '-1');
      expect(write.query['region_id'], '7');
      expect(write.body!['center_id'], 101);
      expect(write.body!['region_id'], -1);
      expect(write.body!['title'], 'گردش‌کار آزمایش');
      expect(_stepFor(write.body, 'SECRETARY')['role_id'], 5);
      expect(_stepFor(write.body, 'COUNSELOR')['role_id'], isNull);
      expect(_stepFor(write.body, 'REGISTRATION')['enabled'], isTrue);
      expect(_stepFor(write.body, 'MEDIATOR')['enabled'], isFalse);
      expect(lastResult?.saved, isTrue);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('گردش‌کار موجود: PUT روی همان شناسه، نقش موجود حفظ می‌شود', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: false,
        centerId: 101,
        regionId: -1,
        existing: WorkflowModel.fromJson(
          _workflowJson(
            id: 77,
            centerId: 101,
            regionId: -1,
            steps: [
              _stepRow('REGISTRATION', 'ثبت‌نام', position: 1, locked: true),
              _stepRow(
                'SECRETARY',
                'منشی / پذیرش',
                position: 2,
                canAssignRole: true,
                roleId: 5,
                roleName: 'منشی مرکز ۱۰۱',
              ),
            ],
          ),
        ),
      );
      expect(find.text('منشی مرکز ۱۰۱'), findsWidgets);

      await pressPrimary(tester, 'ذخیره تغییرات');

      final write = sent.lastWhere((r) => r.method == 'PUT');
      expect(write.path, endsWith('/matchmaking/workflow/77/'));
      expect(write.query['center_id'], '-1');
      expect(write.query['region_id'], '7');
      expect(_stepFor(write.body, 'SECRETARY')['role_id'], 5);
      expect(sent.where((r) => r.path.endsWith('/create/')), isEmpty);
      expect(lastResult?.saved, isTrue);
    });

    testWidgets('دامنهٔ بی‌نقش: راهنمای «هنوز نقشی ندارد» + دکمهٔ ایجاد نقش', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: false,
        centerId: 101,
        regionId: -1,
        roles: const [],
      );
      expect(find.textContaining('این دامنه هنوز نقشی ندارد'), findsNWidgets(2));
      expect(find.byTooltip('ایجاد نقش تازه در همین دامنه'), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('خطای validator: دیالوگ باز می‌ماند، پیام فارسی + «تلاش دوباره»', (
      tester,
    ) async {
      await openSetupDialog(
        tester,
        deferred: false,
        centerId: 101,
        regionId: -1,
        writeError: 'نقش «منشی مرکز ۱۰۱» در دامنهٔ این گردش‌کار مجاز نیست',
      );
      await pressPrimary(tester, 'ایجاد گردش‌کار اختصاصی');

      expect(
        find.text('نقش «منشی مرکز ۱۰۱» در دامنهٔ این گردش‌کار مجاز نیست'),
        findsOneWidget,
      );
      expect(find.text('تلاش دوباره'), findsOneWidget);
      expect(lastResult, isNull);
      expect(find.byType(AdminDropdown<int>), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  // ============================================================
  // ۴) گاردهای منبع — تیک و ساختِ بی‌دیالوگ برنمی‌گردد
  // ============================================================

  group('گاردهای منبع', () {
    const field = 'lib/app/pages/regions/components/_org_workflow_field.dart';
    const centerDialog =
        'lib/app/pages/regions/components/_center_form_dialog.dart';
    const regionDialog =
        'lib/app/pages/regions/components/_region_form_dialog.dart';

    test('بخش گردش‌کار: تیک و کلونِ بی‌دیالوگ حذف شد', () {
      final src = _flat(File(field).readAsStringSync());
      expect(src.contains('OrgWorkflowCreateToggle'), isFalse);
      expect(src.contains('assignOrgWorkflow'), isFalse);
      expect(src.contains('KitToggle(value: value'), isFalse);
      expect(src.contains('.clone('), isFalse);
      // هر دو دکمهٔ حالت ویرایش به همان دیالوگ می‌روند
      expect(src, contains('_openSetup()'));
      expect(src, contains("label: 'انتخاب نقش مراحل'"));
      expect(src, contains("label: 'ایجاد گردش‌کار اختصاصی'"));
      expect(src, contains('deferred: false'));
      expect(src, contains('existing: _active'));
    });

    test('دیالوگ مرکز و موسسه: فیلد ایجاد دکمه‌ای است، نه تیک', () {
      for (final path in [centerDialog, regionDialog]) {
        final src = _flat(File(path).readAsStringSync());
        expect(src.contains('_createDedicatedWorkflow'), isFalse,
            reason: '$path نباید تیک حالت ایجاد داشته باشد');
        expect(src.contains('OrgWorkflowCreateToggle'), isFalse, reason: path);
        // خودِ بخش گردش‌کار هیچ سوییچی نمی‌سازد (سوییچ‌های وضعیتِ فرم بیرون‌اند)
        final builder = _workflowBuilder(path);
        expect(builder.contains('KitToggle'), isFalse, reason: path);
        expect(builder, contains('OrgWorkflowCreateField('));
        expect(builder, contains('plan: _workflowPlan'));
        expect(builder, contains('OrgWorkflowField('));
        expect(src, contains('List<OrgWorkflowStepPlan>? _workflowPlan'),
            reason: path);
      }
    });

    test('دیالوگ‌ها: deferred پیش از ذخیره و دامنهٔ واقعی پس از ذخیره', () {
      final region = _flat(File(regionDialog).readAsStringSync());
      expect(region, contains('deferred: true'));
      expect(region, contains('deferred: false'));
      expect(region, contains('initialSteps: _workflowPlan'));
      expect(region, contains('centerId: -1, regionId: newRegionId'));

      final center = _flat(File(centerDialog).readAsStringSync());
      expect(center, contains('deferred: true'));
      expect(center, contains('deferred: false'));
      expect(center, contains('initialSteps: _workflowPlan'));
      expect(center, contains('centerId: newCenterId, regionId: -1'));
    });

    test('دیالوگ مشترک: نقش از for_* و مقصد از target_* (کانال‌ها قاتی نمی‌شوند)', () {
      final src = _flat(
        File('lib/app/pages/regions/components/_org_workflow_setup_dialog.dart')
            .readAsStringSync(),
      );
      expect(src, contains('forCenterId: widget.centerId'));
      expect(src, contains('forRegionId: widget.regionId'));
      expect(src, contains('targetCenterId: widget.centerId'));
      expect(src, contains('targetRegionId: widget.regionId'));
      expect(src, contains('centerId: widget.requesterCenterId'));
      expect(src, contains('regionId: widget.requesterRegionId'));
      // ایجاد نقش با همان دیالوگ پروژه و در دامنهٔ مقصد
      expect(src, contains('showRoleFormDialog('));
      expect(src, contains('presetName: step.title'));
      expect(src, contains('centerId: widget.centerId'));
      // کد/شناسه دیگر ورودی مدیر نیست: دیالوگ نقش هیچ code نمی‌فرستد
      final roleForm = _flat(
        File('lib/app/pages/access_control/role_form_dialog.dart')
            .readAsStringSync(),
      );
      expect(roleForm, isNot(contains("'code':")));
      expect(roleForm, isNot(contains('autoCode')));
      expect(roleForm, isNot(contains('_generateCode')));
      // در deferred هیچ نوشتنی انجام نمی‌شود
      expect(src, contains('if (widget.deferred)'));
    });
  });
}
