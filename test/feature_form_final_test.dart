// test/feature_form_final_test.dart
//
// فرم «تعریف قابلیت جدید» چیزی را که در کد نیست نمی‌سازد: نام، نوع، واحد،
// دامنه و شمارشِ هر قابلیت را همان سرویسی تعیین می‌کند که در سرور آن کلید را
// گیت می‌کند (`subscriptions/services/feature_registry.py` →
// `admin/feature-registry/`). پس کد آزاد تایپ نمی‌شود، فهرست ماژول فقط
// ماژول‌های دارای گیت است، و بی‌انتخاب از همان فهرست فرم بسته می‌ماند.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/features_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Object ok(Object data) => {
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': data,
};

/// یک ردیف کاتالوگ — همان کلیدهایی که `registry_options()` برمی‌گرداند.
Map<String, dynamic> decl({
  required String module,
  required int moduleId,
  required String moduleName,
  required String code,
  required String title,
  required String type,
  required String unit,
  required String scope,
  required String usageKey,
  String reset = 'NONE',
  bool metered = true,
  bool unlimited = true,
  bool overridable = true,
  int sortOrder = 0,
  String gate = '',
  bool enforced = true,
  int? featureId,
}) => {
  'code': code,
  'full_key': '$module.$code',
  'module_code': module,
  'module_id': moduleId,
  'module_name': moduleName,
  'title': title,
  'description': 'توضیحِ آزمونِ کاتالوگ',
  'feature_type': type,
  'unit': unit,
  'scope_type': scope,
  'usage_key': usageKey,
  'default_reset_type': reset,
  'is_metered': metered,
  'supports_unlimited': unlimited,
  'supports_addon': true,
  'supports_override': overridable,
  'sort_order': sortOrder,
  'gate': gate,
  'enforced': enforced,
  'feature_id': featureId,
  'registered': featureId != null,
  'is_active': true,
};

/// ردیف‌های همسان‌گزینی (متقاضی) — سه‌تای اول رکورد جدول دارند.
List<Map<String, dynamic>> get _mm => [
  decl(
    module: 'matchmaking',
    moduleId: 7,
    moduleName: 'همسان‌گزینی',
    code: 'smart_search',
    title: 'جستجوی هوشمند',
    type: 'QUOTA',
    unit: 'count',
    scope: 'CUSTOMER',
    usageKey: 'smart_searches',
    reset: 'MONTHLY',
    sortOrder: 10,
    gate: 'subscriptions.services.matchmaking_gate.smart_search_reservation',
    featureId: 5,
  ),
  decl(
    module: 'matchmaking',
    moduleId: 7,
    moduleName: 'همسان‌گزینی',
    code: 'match_request',
    title: 'درخواست معرفی',
    type: 'QUOTA',
    unit: 'count',
    scope: 'CUSTOMER',
    usageKey: 'match_requests',
    reset: 'MONTHLY',
    sortOrder: 20,
    gate: 'subscriptions.services.matchmaking_gate.require_match_request_quota',
    featureId: 6,
  ),
  decl(
    module: 'matchmaking',
    moduleId: 7,
    moduleName: 'همسان‌گزینی',
    code: 'profile_photo',
    title: 'تصویر پروفایل',
    type: 'ACCESS',
    unit: 'boolean',
    scope: 'CUSTOMER',
    usageKey: 'profile_photo',
    metered: false,
    unlimited: false,
    sortOrder: 30,
    gate: 'subscriptions.services.matchmaking_gate.require_profile_photo',
    featureId: 7,
  ),
  decl(
    module: 'matchmaking',
    moduleId: 7,
    moduleName: 'همسان‌گزینی',
    code: 'ai_compare',
    title: 'مقایسه AI',
    type: 'QUOTA',
    unit: 'count',
    scope: 'CUSTOMER',
    usageKey: 'ai_compares',
    reset: 'MONTHLY',
    sortOrder: 40,
    enforced: false,
  ),
];

/// فضای ابری تازه گیت شده (بدون رکورد) و دوره که رکوردش هست.
List<Map<String, dynamic>> get _rest => [
  decl(
    module: 'cloud',
    moduleId: 8,
    moduleName: 'فضای ابری',
    code: 'storage_gb',
    title: 'فضای ذخیره‌سازی',
    type: 'LIMIT',
    unit: 'gb',
    scope: 'CENTER',
    usageKey: 'storage_gb',
    metered: false,
    sortOrder: 10,
    gate: 'subscriptions.services.storage_service.StorageService.require_room',
  ),
  decl(
    module: 'course',
    moduleId: 12,
    moduleName: 'دوره',
    code: 'certificate',
    title: 'گواهینامهٔ دوره',
    type: 'ACCESS',
    unit: 'boolean',
    scope: 'CENTER',
    usageKey: 'certificate',
    metered: false,
    unlimited: false,
    sortOrder: 10,
    gate: 'course.services.certificate._require_certificate_capability',
    featureId: 9,
  ),
];

Object catalogBody() => ok([..._mm, ..._rest]);

/// بدنه‌ای که سرور برای «قابلیت ثبت‌شده» برمی‌گرداند.
Map<String, dynamic> get savedRow => {
  'id': 77,
  'module': 7,
  'module_code': 'matchmaking',
  'code': 'ai_compare',
  'full_key': 'matchmaking.ai_compare',
  'title': 'مقایسه AI',
  'feature_type': 'QUOTA',
  'unit': 'count',
  'scope_type': 'CUSTOMER',
  'default_reset_type': 'MONTHLY',
  'supports_unlimited': true,
  'supports_addon': true,
  'supports_override': true,
  'is_metered': true,
  'is_active': true,
  'min_interval_days': 0,
  'sort_order': 0,
};

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.features = const []});

  /// قابلیت‌های ثبت‌شدهٔ همان ماژول — فرم با آن‌ها تکراری بودن کد را می‌گیرد.
  final List<Map<String, dynamic>> features;
  final sent = <Map<String, dynamic>>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    if (o.path.contains('admin/feature-registry/')) return _json(catalogBody());
    if (o.path.contains('admin/features/')) {
      if (o.method == 'POST' || o.method == 'PATCH') {
        sent.add(Map<String, dynamic>.from(o.data as Map));
        return _json(ok(savedRow));
      }
      return _json(ok(features));
    }
    return _json(ok(const {}));
  }

  ResponseBody _json(Object body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

_FakeAdapter _mount(
  WidgetTester tester, {
  List<Map<String, dynamic>>? features,
}) {
  final adapter = _FakeAdapter(features: features ?? const []);
  ApiClient().dio.httpClientAdapter = adapter;
  return adapter;
}

Future<void> _openCreate(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showFeatureFormDialog(context),
          child: const Text('باز کن'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('باز کن').last);
  await tester.pumpAndSettle();
}

/// ورودی برچسب‌دار (KitTextField همان برچسب را بالای فیلد می‌گذارد).
Finder _labeled(String label) => find
    .ancestor(
      of: find.text(label),
      matching: find.byType(KitTextField),
    )
    .first;

Future<void> _enter(WidgetTester tester, String label, String value) async {
  final field = find.descendant(
    of: _labeled(label),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

bool _enabled(WidgetTester tester, String label) =>
    tester
        .widget<TextField>(
          find.descendant(of: _labeled(label), matching: find.byType(TextField)),
        )
        .enabled ??
    true;

String _text(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: _labeled(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

Future<void> _openModules(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('module'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _pickModule(WidgetTester tester, String label) async {
  await _openModules(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _openCatalog(WidgetTester tester) async {
  final pick = find.byKey(const ValueKey('feature-pick'));
  await tester.ensureVisible(pick);
  await tester.tap(pick);
  await tester.pumpAndSettle();
}

Future<void> _searchCatalog(WidgetTester tester, String q) async {
  await tester.enterText(find.byKey(const ValueKey('catalog-search')), q);
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String title) async {
  final row = find.ancestor(
    of: find.text(title),
    matching: find.byType(ListTile),
  );
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final button = find.text('ثبت قابلیت');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _toggle(WidgetTester tester, String label) async {
  final row = find
      .ancestor(of: find.text(label), matching: find.byType(Row))
      .first;
  final toggle = find.descendant(of: row, matching: find.byType(KitToggle));
  await tester.ensureVisible(toggle);
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

/// ماژول + انتخاب قابلیت از کاتالوگ؛ همان دو کاری که کاربر می‌کند.
Future<void> _pickFeature(WidgetTester tester, String moduleLabel, String title) async {
  await _pickModule(tester, moduleLabel);
  await _openCatalog(tester);
  await _choose(tester, title);
}

Map<String, dynamic> _payload(_FakeAdapter a) => a.sent.last;

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('بی‌انتخاب از فهرست کد فرم بسته است و هویت تایپ‌شدنی نیست', (
    tester,
  ) async {
    final adapter = _mount(tester);
    await _openCreate(tester);

    final values = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((e) => e.controller.text)
        .toList();
    expect(values, everyElement(isEmpty));

    // کد/عنوان/توضیح/کلید مصرف در حالت ساخت خاموش‌اند؛ منبعشان کد است.
    expect(_enabled(tester, 'کد (از کد سامانه)'), isFalse);
    expect(_enabled(tester, 'عنوان'), isFalse);
    expect(_enabled(tester, 'توضیح'), isFalse);
    expect(_enabled(tester, 'کلید مصرف'), isFalse);
    expect(find.text('اول ماژول را انتخاب کنید'), findsOneWidget);

    await _submit(tester);
    expect(
      find.textContaining('قابلیت را از فهرست کد انتخاب کنید'),
      findsWidgets,
      reason: 'بی‌انتخاب قابلیت نباید درخواستی برود',
    );
    expect(adapter.sent, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('فهرست ماژول از کاتالوگ گیت‌ها می‌آید، نه از همهٔ اپ‌ها', (
    tester,
  ) async {
    _mount(tester);
    await _openCreate(tester);
    await _openModules(tester);

    expect(
      find.byType(DropdownMenuItem<int>),
      findsNWidgets(3),
      reason: 'فقط همسان‌گزینی/فضای ابری/دوره کلیدِ گیت‌شده دارند',
    );
    expect(find.text('فضای ابری (cloud)'), findsWidgets);
    expect(find.text('دوره (course)'), findsWidgets);
    expect(find.text('بلاگ (blog)'), findsNothing);
  });

  testWidgets('انتخابگر کاتالوگ: ثبت‌شده‌ها بسته‌اند، جستجو فیلتر می‌کند', (
    tester,
  ) async {
    _mount(tester);
    await _openCreate(tester);
    await _pickModule(tester, 'همسان‌گزینی (matchmaking)');
    await _openCatalog(tester);

    expect(find.text('قابلیت‌های همسان‌گزینی'), findsOneWidget);
    expect(find.text('۴ کلید در کد'), findsOneWidget);
    expect(find.textContaining('قبلاً ثبت شده'), findsNWidgets(3));
    expect(find.textContaining('گیت: smart_search_reservation'), findsOneWidget);

    await _searchCatalog(tester, 'مقایسه');
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('۱ از ۴ کلید'), findsOneWidget);
    // ردیفی که هنوز هیچ سرویسی جلوی کاری را نمی‌گیرد، علامت هشدار دارد.
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);

    await _choose(tester, 'مقایسه AI');
    expect(find.text('مقایسه AI (ai_compare)'), findsOneWidget);
    expect(find.text('کلید کامل: matchmaking.ai_compare'), findsOneWidget);
    expect(find.text('هنوز در کد جلوی کاری را نمی‌گیرد'), findsOneWidget);
  });

  testWidgets('هویت از کاتالوگ برداشته شد، قفل می‌ماند و به سرور می‌رود', (
    tester,
  ) async {
    final adapter = _mount(tester);
    await _openCreate(tester);
    await _pickFeature(tester, 'همسان‌گزینی (matchmaking)', 'مقایسه AI');

    expect(_text(tester, 'کد (از کد سامانه)'), 'ai_compare');
    expect(_text(tester, 'عنوان'), 'مقایسه AI');
    expect(_text(tester, 'کلید مصرف'), 'ai_compares');
    expect(_enabled(tester, 'کد (از کد سامانه)'), isFalse);
    expect(_enabled(tester, 'عنوان'), isFalse);
    expect(find.text('بازنشانی پیش‌فرض'), findsOneWidget);
    // شمارش را کد گفته؛ کلیدِ قابل‌فروش بودنش در فرم نیست.
    expect(find.text('شمارش‌شونده باشد'), findsNothing);
    expect(find.textContaining('شمارش مصرف را کد تعیین کرده است'), findsOneWidget);

    await _enter(tester, 'فاصلهٔ بین دو مصرف', 'abc');
    await _submit(tester);
    expect(find.textContaining('بین ۰ تا ۳۶۵۰ روز'), findsWidgets);
    expect(adapter.sent, isEmpty);

    await _enter(tester, 'فاصلهٔ بین دو مصرف', '3');
    await _enter(tester, 'ترتیب نمایش', '12');
    await _submit(tester);

    final payload = _payload(adapter);
    expect(payload['module'], 7);
    expect(payload['code'], 'ai_compare');
    expect(payload['title'], 'مقایسه AI');
    expect(payload['usage_key'], 'ai_compares');
    expect(payload['feature_type'], 'QUOTA');
    expect(payload['unit'], 'count');
    expect(payload['scope_type'], 'CUSTOMER');
    expect(payload['default_reset_type'], 'MONTHLY');
    expect(payload['min_interval_days'], 3);
    expect(payload['is_metered'], isTrue);
    expect(payload['supports_override'], isTrue);
    expect(payload['sort_order'], 12);
  });

  testWidgets('سقفِ بی‌شمارش از کد، همهٔ ماشین شمارش را از فرم برمی‌دارد', (
    tester,
  ) async {
    final adapter = _mount(tester);
    await _openCreate(tester);
    await _pickFeature(tester, 'فضای ابری (cloud)', 'فضای ذخیره‌سازی');

    expect(find.text('بازنشانی پیش‌فرض'), findsNothing);
    expect(find.text('فاصلهٔ بین دو مصرف'), findsNothing);
    expect(find.text('سهمیهٔ نامحدود پشتیبانی شود'), findsNothing);
    expect(find.text('شمارش‌شونده باشد'), findsNothing);
    expect(find.textContaining('کلید کامل: cloud.storage_gb'), findsOneWidget);
    // دامنه از کد می‌آید و قفل است: فقط «مرکز» دیده می‌شود.
    expect(find.text('مرکز'), findsOneWidget);
    expect(find.text('متقاضی'), findsNothing);

    await _submit(tester);
    final payload = _payload(adapter);
    expect(payload['module'], 8);
    expect(payload['code'], 'storage_gb');
    expect(payload['feature_type'], 'LIMIT');
    expect(payload['unit'], 'gb');
    expect(payload['scope_type'], 'CENTER');
    expect(payload['is_metered'], isFalse);
    expect(payload['supports_unlimited'], isFalse);
    expect(payload['default_reset_type'], 'NONE');
    expect(payload['min_interval_days'], 0);
  });

  testWidgets('تغییر ماژول انتخاب قبلی را می‌اندازد تا کلید اشتباهی ثبت نشود', (
    tester,
  ) async {
    _mount(tester);
    await _openCreate(tester);
    await _pickFeature(tester, 'همسان‌گزینی (matchmaking)', 'مقایسه AI');
    expect(find.text('کلید کامل: matchmaking.ai_compare'), findsOneWidget);

    await _pickModule(tester, 'دوره (course)');
    expect(find.text('جستجو در قابلیت‌های این ماژول…'), findsOneWidget);
    expect(find.textContaining('کلید کامل:'), findsNothing);
    expect(_text(tester, 'کد (از کد سامانه)'), isEmpty);
    expect(_text(tester, 'عنوان'), isEmpty);

    await _openCatalog(tester);
    expect(find.text('قابلیت‌های دوره'), findsOneWidget);
    // تنها کلیدِ دوره از قبل رکورد دارد؛ چیزی برای ساختن نمی‌ماند.
    expect(find.textContaining('قبلاً ثبت شده'), findsOneWidget);
    await tester.tap(find.text('بستن').last);
    await tester.pumpAndSettle();
    expect(find.text('مقایسه AI (ai_compare)'), findsNothing);
  });

  testWidgets('رکوردِ هم‌کد در همان ماژول، پیش از ارسال رد می‌شود', (
    tester,
  ) async {
    // کاتالوگ «مقایسه AI» را بی‌رکورد می‌گوید ولی فهرست قابلیت‌ها خلافش را
    // نشان می‌دهد — یعنی کاتالوگ و جدول هم‌زمان نشده‌اند؛ فرم باید بگیرد.
    final adapter = _mount(tester, features: [savedRow]);
    await _openCreate(tester);
    await _pickFeature(tester, 'همسان‌گزینی (matchmaking)', 'مقایسه AI');
    await _submit(tester);

    expect(find.textContaining('قبلاً قابلیتی با همین کد'), findsWidgets);
    expect(adapter.sent, isEmpty);
  });

  testWidgets('پرچم‌های خط‌مشی فروش دست ادمین می‌ماند، حتی با هویت قفل', (
    tester,
  ) async {
    final adapter = _mount(tester);
    await _openCreate(tester);
    await _pickFeature(tester, 'همسان‌گزینی (matchmaking)', 'مقایسه AI');

    await _toggle(tester, 'سهمیهٔ نامحدود پشتیبانی شود');
    await _submit(tester);

    final payload = _payload(adapter);
    expect(payload['supports_unlimited'], isFalse);
    expect(payload['code'], 'ai_compare');
    expect(payload['feature_type'], 'QUOTA');
    expect(payload['is_metered'], isTrue);
  });
}
