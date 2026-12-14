// test/feature_form_prefill_test.dart
//
// دیالوگ «ویرایش قابلیت» باید هر دو طرف یک دور بسته باشد: هویت (نام، نوع،
// واحد، دامنه، شمارش) از کاتالوگِ گیت‌های کد بیاید و قفل باشد، ولی خط‌مشی
// فروش و متن‌های سرور — به‌ویژه کلید مصرفی که رکوردهای مصرف با آن نوشته شده‌اند
// — دست‌نخورده برگردند. پیش از این، توضیح نه در مدل خوانده می‌شد و نه پر
// می‌شد، و usage_key هر بار با کلید کامل جایگزین می‌شد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/features_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// همان ردیفی که بک‌اند برای یک قابلیت برمی‌گرداند (`module` هم هست).
const featureRow = <String, dynamic>{
  'id': 5,
  'module': 7,
  'module_code': 'matchmaking',
  'code': 'smart_search',
  'full_key': 'matchmaking.smart_search',
  'title': 'جستجوی هوشمند',
  'description': 'تا ۳۰ جستجو در ماه',
  'usage_key': 'search_quota',
  'feature_type': 'QUOTA',
  'unit': 'request',
  'scope_type': 'CUSTOMER',
  'default_reset_type': 'MONTHLY',
  'supports_unlimited': true,
  'supports_addon': true,
  'supports_override': false,
  'is_metered': true,
  'is_active': true,
  'min_interval_days': 3,
  'sort_order': 12,
};

/// ردیفی که کاتالوگِ کد نمی‌شناسد: هویتش باید دست‌ورز بماند.
const legacyRow = <String, dynamic>{
  'id': 31,
  'module': 21,
  'module_code': 'blog',
  'code': 'hero_slider',
  'full_key': 'blog.hero_slider',
  'title': 'اسلایدر صفحهٔ نخست',
  'description': '',
  'usage_key': '',
  'feature_type': 'ACCESS',
  'unit': 'boolean',
  'scope_type': 'CENTER',
  'default_reset_type': 'NONE',
  'supports_unlimited': false,
  'supports_addon': false,
  'supports_override': false,
  'is_metered': false,
  'is_active': true,
  'min_interval_days': 0,
  'sort_order': 0,
};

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
  // توضیحِ کاتالوگ با توضیحِ سرور فرق دارد تا معلوم شود کدام در فرم می‌نشیند.
  'description': 'متنِ کاتالوگِ کد',
  'feature_type': type,
  'unit': unit,
  'scope_type': scope,
  'usage_key': usageKey,
  'default_reset_type': reset,
  'is_metered': metered,
  'supports_unlimited': unlimited,
  'supports_addon': true,
  'supports_override': true,
  'sort_order': 0,
  'gate': gate,
  'enforced': enforced,
  'feature_id': featureId,
  'registered': featureId != null,
  'is_active': true,
};

/// کاتالوگ: واحدِ جستجوی هوشمند در کد «count» است، هرچه جدول قدیمی بگوید.
Object catalogBody() => ok([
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
    gate: 'subscriptions.services.matchmaking_gate.smart_search_reservation',
    featureId: 5,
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
    gate: 'subscriptions.services.matchmaking_gate.require_profile_photo',
    featureId: 7,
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
    gate: 'course.services.certificate._require_certificate_capability',
    featureId: 9,
  ),
]);

Object ok(Object data) => {
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': data,
};

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.saved);

  /// بدنه‌ای که سرور برای «ذخیره شد» برمی‌گرداند.
  final Map<String, dynamic> saved;
  final sent = <String, Map<String, dynamic>>{};

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    if (o.data is Map) {
      sent[o.method] = Map<String, dynamic>.from(o.data as Map);
    }
    if (o.path.contains('admin/feature-registry/')) return _json(catalogBody());
    return _json(ok(saved));
  }

  ResponseBody _json(Object body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

_FakeAdapter _mount(WidgetTester tester, Map<String, dynamic> saved) {
  final adapter = _FakeAdapter(saved);
  ApiClient().dio.httpClientAdapter = adapter;
  return adapter;
}

Future<void> _openEdit(WidgetTester tester, Map<String, dynamic> row) async {
  tester.view.physicalSize = const Size(1400, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showFeatureFormDialog(
            context,
            existing: FeatureModel.fromJson(Map<String, dynamic>.from(row)),
          ),
          child: const Text('ویرایش'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('ویرایش').last);
  await tester.pumpAndSettle();
}

Finder _labeled(String label) => find
    .ancestor(
      of: find.text(label),
      matching: find.byType(KitTextField),
    )
    .first;

String _text(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: _labeled(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

bool _enabled(WidgetTester tester, String label) =>
    tester
        .widget<TextField>(
          find.descendant(of: _labeled(label), matching: find.byType(TextField)),
        )
        .enabled ??
    true;

String _dropValue(WidgetTester tester, String key) =>
    tester.widget<DropdownButton<String>>(find.byKey(ValueKey(key))).value!;

bool _dropEnabled(WidgetTester tester, String key) =>
    tester
        .widget<DropdownButton<String>>(find.byKey(ValueKey(key)))
        .onChanged !=
    null;

int _moduleValue(WidgetTester tester) =>
    tester.widget<DropdownButton<int>>(find.byKey(const ValueKey('module')))
        .value!;

Future<void> _openDrop(WidgetTester tester, Key key) async {
  final button = find.byKey(key);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final button = find.text('ذخیره تغییرات');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('مدل قابلیت، توضیح و کلید مصرف و شناسهٔ ماژول را از سرور می‌خواند', () {
    final f = FeatureModel.fromJson(Map<String, dynamic>.from(featureRow));
    expect(f.description, 'تا ۳۰ جستجو در ماه');
    expect(f.usageKey, 'search_quota');
    expect(f.moduleId, 7);
  });

  testWidgets('ویرایش: هویت از کاتالوگ قفل می‌شود، متن و خط‌مشی سرور می‌ماند', (
    tester,
  ) async {
    _mount(tester, featureRow);
    await _openEdit(tester, featureRow);

    // ماژول از کاتالوگِ همان کلید کامل یافته شد، نه از دستِ کاربر.
    expect(find.text('همسان‌گزینی (matchmaking)'), findsOneWidget);
    expect(_moduleValue(tester), 7);
    // «شکل» از کد می‌آید: واحد در جدول request بود ولی کد count گفته است.
    expect(_dropValue(tester, 'type'), 'QUOTA');
    expect(_dropValue(tester, 'unit'), 'count');
    expect(_dropValue(tester, 'scope'), 'CUSTOMER');
    expect(_dropValue(tester, 'reset'), 'MONTHLY');
    expect(_dropEnabled(tester, 'unit'), isFalse);
    // ولی عنوان/توضیح/کلید مصرف از ردیف سرور ماند (نه متنِ کاتالوگ).
    expect(_text(tester, 'عنوان'), 'جستجوی هوشمند');
    expect(find.text('تا ۳۰ جستجو در ماه'), findsOneWidget);
    expect(_text(tester, 'کلید مصرف'), 'search_quota');
    expect(_text(tester, 'کد (از کد سامانه)'), 'smart_search');
    expect(_enabled(tester, 'کد (از کد سامانه)'), isFalse);
    // فاصله و ترتیب، که هیچ‌وقت در فرم نبودند، بازیابی شده‌اند.
    expect(_text(tester, 'فاصلهٔ بین دو مصرف'), '3');
    expect(_text(tester, 'ترتیب نمایش'), '12');
    // ویزارد پلن دامنهٔ «کاربر» را نمی‌شناسد؛ گزینه‌های قفل هم همان سه‌اند.
    expect(find.text('بولی'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ذخیرهٔ ویرایش همان کلید مصرف و خط‌مشی را برای سرور می‌فرستد', (
    tester,
  ) async {
    final adapter = _mount(tester, featureRow);
    await _openEdit(tester, featureRow);
    await _submit(tester);

    final sent = adapter.sent['PATCH'];
    expect(sent, isNotNull, reason: 'فرم درخواست ذخیره را نفرستاد');
    expect(sent!['module'], 7);
    expect(sent['code'], 'smart_search');
    expect(sent['usage_key'], 'search_quota');
    expect(sent['description'], 'تا ۳۰ جستجو در ماه');
    expect(sent['min_interval_days'], 3);
    expect(sent['supports_override'], isFalse);
    expect(sent['sort_order'], 12);
    expect(sent['default_reset_type'], 'MONTHLY');
  });

  testWidgets('فهرست ماژول از کاتالوگ گیت‌هاست؛ اپ بی‌گیت پیشنهاد نمی‌شود', (
    tester,
  ) async {
    _mount(tester, featureRow);
    await _openEdit(tester, featureRow);
    await _openDrop(tester, const ValueKey('module'));

    expect(find.text('همسان‌گزینی (matchmaking)'), findsWidgets);
    expect(find.text('دوره (course)'), findsWidgets);
    // فضای ابری در این کاتالوگ ردیفی ندارد و بلاگ هیچ گیتی ندارد.
    expect(find.text('فضای ابری (cloud)'), findsNothing);
    expect(find.text('بلاگ (blog)'), findsNothing);
  });

  testWidgets('ردیفِ بی‌رکوردِ کاتالوگ: ماژولش از خودِ ردیف می‌آید و هویت باز است', (
    tester,
  ) async {
    final adapter = _mount(tester, legacyRow);
    await _openEdit(tester, legacyRow);

    // کاتالوگ «blog.hero_slider» را نمی‌شناسد، پس ماژولش از شناسهٔ ماژولِ خودِ
    // ردیف می‌آید (سرور آن را در پاسخ می‌گذارد).
    expect(_moduleValue(tester), 21);
    expect(find.text('blog (blog)'), findsOneWidget);
    expect(_enabled(tester, 'کد (از کد سامانه)'), isTrue);
    expect(_enabled(tester, 'کلید مصرف'), isTrue);
    expect(_dropEnabled(tester, 'scope'), isTrue);
    expect(find.text('اسلایدر صفحهٔ نخست'), findsWidgets);

    await _openDrop(tester, const ValueKey('scope'));
    // پلن با مخاطب «کاربر» فروخته نمی‌شود، پس این دامنه هرگز پیشنهاد نمی‌شود.
    expect(find.text('کاربر'), findsNothing);
    expect(find.text('مرکز'), findsWidgets);
    await tester.tap(find.text('مرکز').last);
    await tester.pumpAndSettle();

    await _submit(tester);
    final sent = adapter.sent['PATCH'];
    expect(sent, isNotNull, reason: 'ردیف قدیمی نباید از ویرایش بیفتد');
    expect(sent!['module'], 21);
    expect(sent['code'], 'hero_slider');
    expect(sent['scope_type'], 'CENTER');
  });
}
