// test/workflow_admin_test.dart
//
// صفحات مدیریت گردش‌کار (اسپک فرانت ادمین): جدول «ویژگی‌های گردش‌کار»
// فقط‌خواندنی است و جدول «گردش‌کارها» + سه دیالوگ، نوشتن را به endpoint
// خودش می‌برند.
//
// قفل‌های رفتاریِ این تست‌ها:
//   • ترتیب/قفل/جابه‌جایی/تنظیمات هیچ‌جا hard-code نیست — همه از پاسخ می‌آید
//   • ویژگیِ قفل‌شده سوییچ خاموش‌شدن و هندل درگ ندارد
//   • Drag & Drop واقعی فهرست **کامل** کدها را به order/ می‌فرستد
//   • پاسخ `replaced` یعنی نسخهٔ تازه؛ نوشتن بعدی با شناسهٔ تازه است
//   • خطای نوشتن، حالت محلی را تغییر نمی‌دهد (منبع حقیقت پاسخ سرور است)

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_features_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_steps_dialog.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflows_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

// ============================================================
// 🧪 دادهٔ فیک — همان شکل serializerهای matchmaking/api
// ============================================================

const Map<String, String> _placementLabels = {
  'FIXED_START': 'شروع ثابت',
  'REQUIRED': 'اجباری',
  'OPTIONAL': 'اختیاری',
  'FIXED_END': 'پایان ثابت',
};

const Set<String> _mandatoryCodes = {
  'REGISTRATION',
  'PROFILE_FORM',
  'MATCHMAKING',
  'FINAL_RESULT',
};

Map<String, dynamic> _schema(
  String key,
  String type,
  Object? defaultValue, {
  List<String> choices = const [],
}) => {
  'key': key,
  'type': type,
  'default': defaultValue,
  'choices': choices,
};

Map<String, dynamic> _feature(
  int id,
  String code,
  String title,
  String placement, {
  int position = 0,
  bool canAssignRole = false,
  List<Map<String, dynamic>> schema = const [],
}) {
  final settingsSchema = [for (final s in schema) Map<String, dynamic>.from(s)];
  return {
    'id': id,
    'code': code,
    'title': title,
    'placement_type': placement,
    'placement_label': _placementLabels[placement],
    'can_assign_role': canAssignRole,
    'default_position': position,
    'is_active': true,
    // قاعدهٔ بک‌اند: قفل = هر جایگاه غیر از OPTIONAL
    'is_locked': placement != 'OPTIONAL',
    'is_movable': placement == 'OPTIONAL' || placement == 'REQUIRED',
    'mandatory': _mandatoryCodes.contains(code),
    'settings_schema': settingsSchema,
    'default_settings': {
      for (final s in settingsSchema) s['key']: s['default'],
    },
  };
}

/// رجیستری ۹ ویژگی سامانه (از `WorkflowFeatureCode`).
List<Map<String, dynamic>> _featureRows() => [
  _feature(1, 'REGISTRATION', 'ثبت‌نام', 'FIXED_START', position: 1),
  _feature(
    2,
    'PROFILE_FORM',
    'تکمیل فرم همسریابی',
    'FIXED_START',
    position: 2,
  ),
  _feature(3, 'AI_CHAT', 'چت هوشمند', 'OPTIONAL', position: 3),
  _feature(
    4,
    'SECRETARY',
    'منشی / پذیرش',
    'OPTIONAL',
    position: 4,
    canAssignRole: true,
  ),
  _feature(
    5,
    'MEDIATOR',
    'واسط',
    'OPTIONAL',
    position: 5,
    canAssignRole: true,
  ),
  _feature(
    6,
    'COUNSELOR',
    'مشاور',
    'OPTIONAL',
    position: 6,
    canAssignRole: true,
    schema: [
      _schema('allow_course', 'bool', true),
      _schema('allow_test', 'bool', true),
      _schema('allow_clinical', 'bool', true),
      _schema('allow_psychiatry', 'bool', true),
    ],
  ),
  _feature(
    7,
    'MATCHMAKING',
    'همسان‌گزینی و معرفی',
    'REQUIRED',
    position: 7,
    schema: [
      _schema(
        'information_display',
        'choice',
        'FULL',
        choices: ['FULL', 'SUMMARY'],
      ),
    ],
  ),
  _feature(
    8,
    'MEETING',
    'جلسه آشنایی',
    'OPTIONAL',
    position: 8,
    canAssignRole: true,
  ),
  _feature(9, 'FINAL_RESULT', 'نتیجه نهایی', 'FIXED_END', position: 9),
];

Map<String, dynamic> _featureByCode(String code) =>
    _featureRows().firstWhere((f) => f['code'] == code);

Map<String, dynamic> _step(
  String code, {
  required int position,
  bool enabled = true,
  int? roleId,
  Map<String, dynamic>? settings,
}) {
  final feature = _featureByCode(code);
  return {
    'id': 100 + position,
    'position': position,
    'feature_code': code,
    'feature_title': feature['title'],
    'placement_type': feature['placement_type'],
    'is_locked': feature['is_locked'],
    'is_movable': feature['is_movable'],
    'can_assign_role': feature['can_assign_role'],
    'enabled': enabled,
    'role_id': roleId,
    'role_name': roleId == null ? '' : 'مشاور ارشد',
    'role_code': roleId == null ? '' : 'SENIOR_COUNSELOR',
    'settings': settings ?? {
      for (final e in (feature['default_settings'] as Map).entries)
        e.key.toString(): e.value,
    },
    'settings_schema': feature['settings_schema'],
  };
}

/// گردش‌کار مرکز — منشی خاموش است تا «ویژگی حذف‌شده» واقعی دیده شود.
List<Map<String, dynamic>> _centerSteps() => [
  _step('REGISTRATION', position: 1),
  _step('PROFILE_FORM', position: 2),
  _step('AI_CHAT', position: 3),
  _step('SECRETARY', position: 4, enabled: false),
  _step('COUNSELOR', position: 5, roleId: 21),
  _step('MATCHMAKING', position: 6),
  _step('FINAL_RESULT', position: 7),
];

/// گردش‌کار مدیریت کل — زنجیرهٔ متفاوت، بدون چت و مشاور.
List<Map<String, dynamic>> _globalSteps() => [
  _step('REGISTRATION', position: 1),
  _step('PROFILE_FORM', position: 2),
  _step('SECRETARY', position: 3, roleId: 22),
  _step('MATCHMAKING', position: 4),
  _step('FINAL_RESULT', position: 5),
];

Map<String, dynamic> _workflowJson({
  int id = 5,
  String title = 'گردش‌کار مرکز نمونه',
  required List<Map<String, dynamic>> steps,
  String scopeLabel = 'مرکز',
  int centerId = 11,
  int regionId = -1,
  bool isActive = true,
  bool inUse = true,
  bool replaced = false,
}) => {
  'id': id,
  'title': title,
  'center_id': centerId,
  'region_id': regionId,
  'scope_label': scopeLabel,
  'is_active': isActive,
  'is_global': centerId == -1 && regionId == 0,
  'is_region_scoped': false,
  'is_center_scoped': centerId > 0,
  'created_by': 3,
  'created_at': '2026-09-10T08:00:00Z',
  'updated_at': '2026-09-20T08:00:00Z',
  'step_count': steps.length,
  'in_use': inUse,
  'steps': steps,
  'replaced': replaced,
};

// ============================================================
// 🔌 آداپتور Dio — مسیر/بدنهٔ نوشتن‌ها را ضبط می‌کند
// ============================================================

class _Call {
  _Call(this.method, this.path, this.body);

  final String method;
  final String path;
  final Map<String, dynamic>? body;

  bool get isWrite => method == 'POST';

  bool has(String fragment) => path.contains(fragment);
}

class _WorkflowAdapter implements HttpClientAdapter {
  final List<_Call> calls = [];

  /// state زندهٔ «سرور»: نوشتن‌ها همین را عوض می‌کنند تا پاسخ بعدی همان
  /// چیزی باشد که بک‌اند برمی‌گرداند.
  List<Map<String, dynamic>> steps = _centerSteps();
  int workflowId = 5;

  /// اگر ست شود، اولین درخواست نوشتنی با همین پیام فارسی ۴۰۰ می‌گیرد.
  String? failFirstWrite;

  /// اگر true باشد پاسخ نوشتنِ بعدی نسخهٔ تازه (`replaced`) است.
  bool replyReplaced = false;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    final data = o.data;
    final body = data is Map ? Map<String, dynamic>.from(data) : null;
    calls.add(_Call(o.method, o.path, body));

    if (o.method == 'GET') return _json(_ok(_get(o.path)), 200);

    if (failFirstWrite != null) {
      final message = failFirstWrite!;
      failFirstWrite = null;
      return _json({
        'success': false,
        'status_code': 400,
        'message': message,
        'errors': {'steps': [message]},
      }, 400);
    }
    return _json(_ok(_write(o.path, body)), 200);
  }

  _Call lastWrite() => calls.lastWhere((c) => c.isWrite);

  Object _get(String path) {
    if (path.endsWith('features/')) return _featureRows();
    if (path.endsWith('list/')) {
      return [
        _workflowJson(id: workflowId, steps: steps),
        _workflowJson(
          id: 4,
          title: 'گردش‌کار مدیریت کل',
          steps: _globalSteps(),
          scopeLabel: 'مدیریت کل',
          centerId: -1,
          regionId: 0,
          isActive: false,
          inUse: false,
        ),
      ];
    }
    if (path.endsWith('effective/')) {
      return {
        'center_id': 11,
        'inherited': false,
        'source': 'مرکز',
        'workflow': _workflowJson(id: workflowId, steps: steps),
      };
    }
    if (path.endsWith('roles/')) {
      return [
        {'id': 21, 'name': 'مشاور ارشد', 'code': 'SENIOR_COUNSELOR'},
        {'id': 22, 'name': 'منشی', 'code': 'SECRETARY'},
      ];
    }
    return _workflowJson(id: workflowId, steps: steps);
  }

  Object _write(String path, Map<String, dynamic>? body) {
    if (RegExp(r'/order/$').hasMatch(path)) {
      final codes = (body?['features']! as List).cast<String>();
      steps = [
        for (var i = 0; i < codes.length; i++) _reposition(codes[i], i + 1),
      ];
      return _saved();
    }
    final patch = _stepPatch(path, body);
    if (patch != null) {
      final index = steps.indexWhere(
        (s) => s['feature_code'] == patch.featureCode,
      );
      if (index >= 0) steps[index] = {...steps[index], ...patch.changes};
      return _saved();
    }
    if (path.endsWith('create/')) {
      return _workflowJson(id: 6, title: '${body?['title']}', steps: steps);
    }
    return _saved();
  }

  /// (کد ویژگی، تغییرات) برای سه endpoint تک‌مرحله‌ای.
  _Patch? _stepPatch(String path, Map<String, dynamic>? body) {
    for (final entry in const {
      'toggle-feature': 'enabled',
      'step-role': 'role_id',
      'step-settings': 'settings',
    }.entries) {
      // مسیر واقعی dio اسلش پایانی دارد: /toggle-feature/SECRETARY/
      final match = RegExp('/${entry.key}/([^/]+)/?\$').firstMatch(path);
      if (match == null) continue;
      return _Patch(
        match.group(1)!,
        {entry.value: body?[entry.value]},
      );
    }
    return null;
  }

  Map<String, dynamic> _reposition(String code, int position) {
    // ترتیب تازه؛ بقیهٔ دادهٔ همان مرحله دست‌نخورده می‌ماند.
    final previous = _step(
      code,
      position: position,
      enabled: true,
    );
    for (final s in steps) {
      if (s['feature_code'] != code) continue;
      return {...s, 'position': position, 'id': previous['id']};
    }
    return previous;
  }

  Map<String, dynamic> _saved() {
    var replaced = false;
    if (replyReplaced) {
      replyReplaced = false;
      replaced = true;
      workflowId = 9; // بک‌اند جای ویرایش، نسخهٔ تازه می‌سازد
    }
    return _workflowJson(id: workflowId, steps: steps, replaced: replaced);
  }
}

class _Patch {
  _Patch(this.featureCode, this.changes);
  final String featureCode;
  final Map<String, dynamic> changes;
}

Object _ok(Object data) => {
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': data,
};

ResponseBody _json(Object body, int status) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

// ============================================================
// 🛠 هارنس
// ============================================================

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

/// تایمرهای ToastService را تا پایان اجرا می‌کند تا pending timer نماند.
Future<void> _drainToasts(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<_WorkflowAdapter> _pumpPage(
  WidgetTester tester,
  Widget page,
) async {
  final adapter = _WorkflowAdapter();
  ApiClient().dio.httpClientAdapter = adapter;
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => CenterProvider()..setCenter(centerId: 11, regionId: -1),
        ),
      ],
      child: MaterialApp(home: Scaffold(body: page)),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

/// میزبانی که با دکمه، دیالوگ «مدیریت مراحل» را باز می‌کند.
Future<_WorkflowAdapter> _pumpStepsDialog(WidgetTester tester) async {
  final adapter = await _pumpPage(
    tester,
    Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () => showWorkflowStepsDialog(
            context,
            workflowId: 5,
            centerId: 11,
            regionId: -1,
          ),
          child: const Text('باز کردن مراحل'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('باز کردن مراحل'));
  await tester.pumpAndSettle();
  return adapter;
}

Finder _row(String text) => find.ancestor(
  of: find.text(text),
  matching: find.byType(Row),
);

/// سوییچ خودِ ویژگی (ردیف اول)، نه سوییچ‌های تنظیمات.
Finder _featureToggle(String featureTitle) => find
    .descendant(
      of: _row(featureTitle),
      matching: find.byType(KitToggle),
    )
    .first;

Finder _settingToggle(String settingLabel) => find.descendant(
  of: _row(settingLabel),
  matching: find.byType(KitToggle),
);

Finder _dragHandleOf(String featureTitle) => find.descendant(
  of: _row(featureTitle),
  matching: find.byIcon(Icons.drag_handle_rounded),
);

Finder _lockIconOf(String featureTitle) => find.descendant(
  of: _row(featureTitle),
  matching: find.byIcon(Icons.lock_outline_rounded),
);

Finder _togglesInRow(String featureTitle) => find.descendant(
  of: _row(featureTitle),
  matching: find.byType(KitToggle),
);

/// ReorderableListView مثل هر ListView فقط ردیف‌های دیده‌شده را می‌سازد؛
/// برای بررسی ردیف‌های پایینی اول اسکرول می‌کنیم.
Future<void> _scrollStepsToList(WidgetTester tester, double delta) async {
  await tester.drag(find.byType(ReorderableListView), Offset(0, delta));
  await tester.pumpAndSettle();
}

/// ردیفی که زیر viewport است را قابل‌کلیک می‌کند (کلیک روی مختصات بیرون از
/// صفحه بی‌اثر می‌ماند).
Future<void> _revealListRow(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _chooseDropdown(
  WidgetTester tester, {
  required Finder dropdown,
  required String itemLabel,
}) async {
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(itemLabel).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // ------------------------------------------------------ صفحهٔ ویژگی‌ها
  testWidgets('صفحهٔ ویژگی‌ها: قفل/جابه‌جایی/تنظیمات از پاسخ بک‌اند', (
    tester,
  ) async {
    await _pumpPage(tester, const WorkflowFeaturesAdminView());

    expect(find.byType(AdminPage), findsOneWidget);
    expect(find.text('ثبت‌نام'), findsOneWidget);
    expect(find.text('همسان‌گزینی و معرفی'), findsOneWidget);
    // جایگاه با برچسبِ خودِ بک‌اند، نه ترجمهٔ hard-code شدهٔ فرانت
    expect(find.text('شروع ثابت'), findsNWidgets(2));
    expect(find.text('پایان ثابت'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('همسان‌گزینی و معرفی'),
          matching: find.byType(Row),
        ),
        matching: find.text('اجباری'),
      ),
      findsOneWidget,
    );
    // Schema تنظیمات: choice با برچسب فارسی + boolها
    expect(find.textContaining('نمایش اطلاعات: کامل'), findsOneWidget);
    expect(find.textContaining('اجازهٔ دوره: بله'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('صفحهٔ ویژگی‌ها: فیلتر جایگاه کد بک‌اند را مقایسه می‌کند', (
    tester,
  ) async {
    await _pumpPage(tester, const WorkflowFeaturesAdminView());

    await _chooseDropdown(
      tester,
      dropdown: find.byType(AdminDropdown<String>),
      itemLabel: 'اختیاری',
    );

    expect(find.text('چت هوشمند'), findsOneWidget);
    expect(find.text('نتیجه نهایی'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ------------------------------------------------------ صفحهٔ گردش‌کارها
  testWidgets('صفحهٔ گردش‌کارها: زنجیرهٔ خطی و شمارش مراحل فعال', (
    tester,
  ) async {
    await _pumpPage(tester, const WorkflowsAdminView());

    expect(find.text('گردش‌کار مرکز نمونه'), findsOneWidget);
    // منشی خاموش است → در زنجیرهٔ فعال نمی‌آید
    expect(
      find.textContaining('چت هوشمند ← مشاور ← همسان‌گزینی و معرفی'),
      findsOneWidget,
    );
    expect(find.text('۶ از ۷'), findsOneWidget);
    expect(find.text('گردش‌کار مدیریت کل'), findsOneWidget);
    expect(find.text('۵ از ۵'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('دیالوگ ایجاد: بدون عنوان درخواستی ارسال نمی‌شود', (
    tester,
  ) async {
    final adapter = await _pumpPage(tester, const WorkflowsAdminView());

    await tester.tap(find.text('ایجاد گردش‌کار'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ایجاد'));
    await tester.pumpAndSettle();

    expect(find.text('عنوان گردش‌کار الزامی است'), findsOneWidget);
    expect(
      adapter.calls.where((c) => c.has('create/')),
      isEmpty,
      reason: 'اعتبار محلی باید جلوی POST را بگیرد',
    );
  });

  testWidgets('دیالوگ ایجاد: ویژگی‌های قفل همیشه فعال ارسال می‌شوند', (
    tester,
  ) async {
    final adapter = await _pumpPage(tester, const WorkflowsAdminView());

    await tester.tap(find.text('ایجاد گردش‌کار'));
    await tester.pumpAndSettle();
    await tester.tap(_featureToggle('چت هوشمند'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(KitTextField),
        matching: find.byType(TextField),
      ),
      'گردش‌کار کوتاه',
    );
    await tester.tap(find.text('ایجاد'));
    await tester.pumpAndSettle();

    final call = adapter.calls.lastWhere((c) => c.has('create/'));
    final steps = (call.body!['steps']! as List).cast<Map<String, dynamic>>();
    expect(call.body!['title'], 'گردش‌کار کوتاه');
    expect(steps.length, 9);
    bool enabledOf(String code) =>
        steps.firstWhere((s) => s['feature'] == code)['enabled'] == true;

    expect(enabledOf('AI_CHAT'), isFalse);
    for (final code in _mandatoryCodes) {
      expect(enabledOf(code), isTrue, reason: '$code قابل خاموش‌کردن نیست');
    }
    await _drainToasts(tester);
  });

  // ------------------------------------------------------ دیالوگ مراحل
  testWidgets('دیالوگ مراحل: ردیف قفل‌شده سوییچ و هندل درگ ندارد', (
    tester,
  ) async {
    await _pumpStepsDialog(tester);

    expect(find.text('مدیریت مراحل گردش‌کار'), findsOneWidget);
    // جایگاه ثابت → قفل، بدون هندل درگ و بدون سوییچ خاموش‌کردن
    expect(_lockIconOf('ثبت‌نام'), findsOneWidget);
    expect(_dragHandleOf('ثبت‌نام'), findsNothing);
    expect(_togglesInRow('چت هوشمند'), findsOneWidget);
    expect(_dragHandleOf('چت هوشمند'), findsOneWidget);

    // ListView فقط ردیف‌های دیده‌شده را می‌سازد → برای ردیف‌های پایین اسکرول
    await _scrollStepsToList(tester, -400);
    expect(_lockIconOf('نتیجه نهایی'), findsOneWidget);
    expect(_dragHandleOf('نتیجه نهایی'), findsNothing);
    // MATCHMAKING اجباری است (سوییچ ندارد، برچسب «اجباری») ولی جابه‌جا می‌شود
    expect(_lockIconOf('همسان‌گزینی و معرفی'), findsNothing);
    expect(_dragHandleOf('همسان‌گزینی و معرفی'), findsOneWidget);
    expect(_togglesInRow('همسان‌گزینی و معرفی'), findsNothing);
    expect(
      find.descendant(
        of: _row('همسان‌گزینی و معرفی'),
        matching: find.text('اجباری'),
      ),
      findsOneWidget,
    );
    // تنظیمات مشاور با همان چهار کلید schema رندر می‌شود
    expect(find.text('اجازهٔ دوره'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('دیالوگ مراحل: سوییچ ویژگی به toggle-feature همان کد می‌رود', (
    tester,
  ) async {
    final adapter = await _pumpStepsDialog(tester);

    await tester.tap(_featureToggle('منشی / پذیرش'));
    await tester.pumpAndSettle();

    final call = adapter.lastWrite();
    expect(call.path, contains('/workflow/5/toggle-feature/SECRETARY/'));
    expect(call.body, {'enabled': true});
    // پاسخ سرور جای حالت محلی را می‌گیرد، نه برعکس
    expect(
      tester.widget<KitToggle>(_featureToggle('منشی / پذیرش')).value,
      isTrue,
    );
  });

  testWidgets('دیالوگ مراحل: تنظیمات مشاور با همهٔ کلیدهای schema ذخیره می‌شود',
      (tester) async {
        final adapter = await _pumpStepsDialog(tester);

        await tester.tap(_settingToggle('اجازهٔ دوره'));
        await tester.pumpAndSettle();

        final call = adapter.lastWrite();
        expect(call.path, contains('/workflow/5/step-settings/COUNSELOR/'));
        expect(call.body!['settings'], {
          'allow_course': false,
          'allow_test': true,
          'allow_clinical': true,
          'allow_psychiatry': true,
        });
        // پاسخ سرور همان حالت را در UI می‌نشاند
        expect(
          tester.widget<KitToggle>(_settingToggle('اجازهٔ دوره')).value,
          isFalse,
        );
        expect(
          tester.widget<KitToggle>(_settingToggle('اجازهٔ آزمون')).value,
          isTrue,
        );
      });

  testWidgets('دیالوگ مراحل: «خلاصه» را همان کلید choice می‌فرستد', (
    tester,
  ) async {
    final adapter = await _pumpStepsDialog(tester);

    final dropdown = find.descendant(
      of: _row('نمایش اطلاعات'),
      matching: find.byType(AdminDropdown<String>),
    );
    await _revealListRow(tester, dropdown);
    await _chooseDropdown(tester, dropdown: dropdown, itemLabel: 'خلاصه');

    final call = adapter.lastWrite();
    expect(call.path, contains('/workflow/5/step-settings/MATCHMAKING/'));
    expect(call.body!['settings'], {'information_display': 'SUMMARY'});
    // پاسخ سرور: همان ردیف با مقدار تازه
    expect(
      tester.widget<AdminDropdown<String>>(dropdown).value,
      'SUMMARY',
    );
  });

  testWidgets('دیالوگ مراحل: درگ واقعی فهرست کامل کدها را به order/ می‌دهد', (
    tester,
  ) async {
    final adapter = await _pumpStepsDialog(tester);

    // درگ واقعی: ReorderableListView حرکتِ تک‌مرحله‌ای را درگ نمی‌شمارد،
    // پس بین حرکت‌ها باید فریم زد.
    final handle = tester.getCenter(_dragHandleOf('چت هوشمند'));
    final gesture = await tester.startGesture(handle);
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 40));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    final call = adapter.lastWrite();
    expect(call.path, contains('/workflow/5/order/'));
    expect(call.body!['features'], [
      'REGISTRATION',
      'PROFILE_FORM',
      'SECRETARY',
      'AI_CHAT',
      'COUNSELOR',
      'MATCHMAKING',
      'FINAL_RESULT',
    ]);
    // ترتیب تازه از همان پاسخ سرور در UI می‌نشیند
    expect(
      tester.getTopLeft(find.text('چت هوشمند')).dy,
      greaterThan(tester.getTopLeft(find.text('منشی / پذیرش')).dy),
    );
  });

  testWidgets('دیالوگ مراحل: پاسخ replaced شناسهٔ نوشتن بعدی را عوض می‌کند', (
    tester,
  ) async {
    final adapter = await _pumpStepsDialog(tester);
    adapter.replyReplaced = true;

    await tester.tap(_featureToggle('چت هوشمند'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('نسخهٔ تازه ساخته و فعال شد'),
      findsOneWidget,
      reason: 'گردش‌کار در حال استفاده بود؛ جای خود ویرایش نشد',
    );

    await tester.tap(_settingToggle('اجازهٔ دوره'));
    await tester.pumpAndSettle();
    expect(
      adapter.lastWrite().path,
      contains('/workflow/9/step-settings/COUNSELOR/'),
    );
  });

  testWidgets('دیالوگ مراحل: خطای نوشتن حالت محلی را تغییر نمی‌دهد', (
    tester,
  ) async {
    final adapter = await _pumpStepsDialog(tester);
    adapter.failFirstWrite = 'ترتیب ویژگی‌ها نامعتبر است';

    await tester.tap(_settingToggle('اجازهٔ دوره'));
    await tester.pumpAndSettle();

    expect(adapter.lastWrite().path, contains('/step-settings/COUNSELOR/'));
    // منبع حقیقت پاسخ سرور است؛ پس سوییچ باید همان true اول بماند
    expect(tester.widget<KitToggle>(_settingToggle('اجازهٔ دوره')).value, isTrue);
    expect(tester.takeException(), isNull);
    await _drainToasts(tester);
  });
}
