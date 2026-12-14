// test/plan_wizard_content_form_test.dart
//
// ویزارد «ایجاد پلن» باید دقیقاً همان قراردادی را بفرستد که بک‌اند می‌پذیرد
// و هیچ ورودی نمایشی/دادهٔ نمونه نداشته باشد:
// • هیچ مرحله‌ای بدون برآورده شدن قواعد PlanAdminSerializer،
//   SubscriptionPlan.clean و PlanItemCreateSerializer رد نمی‌شود؛
// • مراحل با مخاطب ساخته می‌شوند، نه با دکمهٔ «رد شدن»: متقاضی «ماژول» ندارد
//   و مرکز/منطقه «دوره و آزمون» ندارد، و انتخابی که با عوض‌شدن مخاطب از دامنه
//   بیرون می‌رود در payload نمی‌ماند؛
// • فهرست ماژول‌ها از رجیستری خودِ اپ‌ها (apps.py) می‌آید؛ ردیفی که رکورد
//   CloudModule نداشته باشد یا خاموش باشد قابل انتخاب نیست؛
// • فیلدهای وابسته با هم باز و بسته می‌شوند: واحد مدت ↔ تعداد،
//   renewable/تاریخ پایان ↔ تمدید خودکار، upgrade_allowed ↔ رتبه،
//   نوع پلن ↔ پلن پایهٔ مجاز، مخاطب ↔ دامنهٔ قابلیت؛
// • دوره و آزمون «مجموعه»اند (موردی، دسته/نوع/برچسب، یا نوع آزمون) — نه
//   شناسهٔ خام — و با جستجو از پنجرهٔ انتخاب‌گر برداشته می‌شوند؛
// • سهمیهٔ شمارش‌شونده همیشه value_number می‌برد یا بدون سقف اعلام می‌شود.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/create_plan_wizard_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes, {this.postBody});

  final Map<String, Object Function()> routes;

  /// پاسخ ساخت (POST) یک شیء است، نه فهرست.
  final Object Function()? postBody;
  final calls = <String>[];
  final created = <Map<String, dynamic>>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o.path);
    if (o.method == 'POST' && o.data is Map) {
      created.add(Map<String, dynamic>.from(o.data as Map));
      if (postBody != null) return _json(postBody!());
    }
    for (final entry in routes.entries) {
      if (o.path.contains(entry.key)) return _json(entry.value());
    }
    return _json(ok(const {}));
  }

  ResponseBody _json(Object body) => ResponseBody.fromString(
        jsonEncode(body),
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
}

Object ok(Object data) => {
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': data,
    };

/// پاکت صفحه‌بندی‌شدهٔ کاتالوگ دوره.
Object paged(List<Map<String, dynamic>> rows) => ok({
      'results': rows,
      'count': rows.length,
      'total_pages': 1,
      'current_page': 1,
      'has_next': false,
      'has_previous': false,
    });

/// سهمیهٔ متقاضی، سقفِ مرکز و سقفِ منطقه (LIMIT بدون شمارش مصرف).
List<Map<String, dynamic>> featuresRows() => [
      {
        'id': 5,
        'module_code': 'matchmaking',
        'code': 'smart_search',
        'full_key': 'matchmaking.smart_search',
        'title': 'جستجوی هوشمند',
        'feature_type': 'QUOTA',
        'unit': 'request',
        'scope_type': 'CUSTOMER',
        'default_reset_type': 'MONTHLY',
        'supports_unlimited': true,
        'supports_addon': true,
        'is_metered': true,
        'is_active': true,
        'min_interval_days': 3,
      },
      {
        'id': 6,
        'module_code': 'cloud',
        'code': 'storage_gb',
        'full_key': 'cloud.storage_gb',
        'title': 'فضای مرکز',
        'feature_type': 'QUOTA',
        'unit': 'gb',
        'scope_type': 'CENTER',
        'default_reset_type': 'NONE',
        'supports_unlimited': false,
        'supports_addon': false,
        'is_metered': true,
        'is_active': true,
        'min_interval_days': 0,
      },
      {
        'id': 7,
        'module_code': 'access_control',
        'code': 'staff_seats',
        'full_key': 'access_control.staff_seats',
        'title': 'تعداد کاربر',
        'feature_type': 'LIMIT',
        'unit': 'user',
        'scope_type': 'CENTER',
        'default_reset_type': 'NONE',
        'supports_unlimited': true,
        'supports_addon': false,
        'is_metered': false,
        'is_active': true,
        'min_interval_days': 0,
      },
      {
        'id': 8,
        'module_code': 'cloud',
        'code': 'centers',
        'full_key': 'cloud.centers',
        'title': 'تعداد مرکز',
        'feature_type': 'LIMIT',
        'unit': 'count',
        'scope_type': 'REGION',
        'default_reset_type': 'NONE',
        'supports_unlimited': false,
        'supports_addon': false,
        'is_metered': false,
        'is_active': true,
        'min_interval_days': 0,
      },
    ];

Map<String, dynamic> registryRow(
  String codeName,
  String name,
  String description, {
  Object? moduleId = 1,
  bool active = true,
  int featureCount = 0,
  bool selectable = true,
  String blockedReason = '',
}) =>
    {
      'code_name': codeName,
      'name': name,
      'description': description,
      'module_type': 'optional',
      'app_name': codeName,
      'purchasable': true,
      'module_id': moduleId,
      'is_active': active,
      'feature_count': featureCount,
      'selectable': selectable,
      'blocked_reason': blockedReason.isEmpty ? null : blockedReason,
    };

/// رجیستری apps.py: یک ماژول آمادهٔ فروش، یک ردیف بدون رکورد، یک خاموش.
List<Map<String, dynamic>> registryRows() => [
      registryRow('matchmaking', 'همسان‌گزینی', 'پرونده و جستجوی همسر',
          moduleId: 7, featureCount: 4),
      registryRow('commerce', 'فروشگاه', 'سبد و پرداخت', moduleId: null),
      registryRow('cloud', 'فضای ابری', 'میزبانی فایل',
          moduleId: 8, active: false, featureCount: 1),
    ];

List<Map<String, dynamic>> coursesRows() => [
      {'id': 21, 'title': 'دورهٔ آشنایی'},
      {'id': 22, 'title': 'دورهٔ پیشرفته'},
    ];

List<Map<String, dynamic>> categoriesRows() => [
      {'id': 31, 'title': 'مهارت نرم'},
    ];

List<Map<String, dynamic>> typesRows() => [
      {'id': 41, 'title': 'آنلاین'},
    ];

List<Map<String, dynamic>> tagsRows() => [
      {'id': 51, 'name': 'تازه‌وارد'},
    ];

List<Map<String, dynamic>> examsRows() => [
      {'id': 61, 'name': 'نئون کوتاه', 'exam_type': 'NEO'},
      {'id': 62, 'name': 'کتلل', 'exam_type': 'CATTELL'},
    ];

/// کاتالوگ یک‌پاسخِ فرم: دامنهٔ نشست + ماژول + قابلیت + محتوا.
Object catalogBody({bool moduleVeto = false}) => ok({
      'scope': {
        'center_id': 7,
        'region_id': 3,
        'module_veto': moduleVeto,
        'feature_veto': false,
      },
      'modules': registryRows(),
      'features': featuresRows(),
      'content': {
        'scoped': true,
        'courses': coursesRows(),
        'categories': categoriesRows(),
        'course_types': typesRows(),
        'tags': tagsRows(),
        'exams': examsRows(),
      },
    });

/// پاسخ وتو‌شده: منطقه «تیکت» و «جستجوی هوشمند» را نخریده است.
Object vetoedCatalogBody() {
  final data = Map<String, dynamic>.from(
      (catalogBody() as Map<String, dynamic>)['data'] as Map);
  data['modules'] = [
    ...(data['modules'] as List).cast<Map<String, dynamic>>(),
    registryRow('tickets', 'تیکت', 'پشتیبانی',
        moduleId: 9,
        selectable: false,
        blockedReason: 'موسسه این ماژول را نخریده است'),
  ];
  data['features'] = [
    for (final f in (data['features'] as List).cast<Map<String, dynamic>>())
      if (const {'matchmaking.smart_search', 'cloud.storage_gb'}
          .contains(f['full_key']))
        {
          ...f,
          'selectable': false,
          'blocked_reason': 'موسسه این قابلیت را نخریده است',
        }
      else
        f,
  ];
  return ok(data);
}

Map<String, dynamic> planJson(
  int id,
  String code,
  String title,
  String audience, {
  String type = 'SUBSCRIPTION',
  bool active = true,
  int price = 100000,
}) =>
    {
      'id': id,
      'code': code,
      'title': title,
      'plan_type': type,
      'audience_type': audience,
      'duration_value': 1,
      'duration_unit': 'MONTH',
      'price': price,
      'is_active': active,
      'items': const [],
    };

/// پلن‌های ثبت‌شده: دو اشتراک فعال (متقاضی و مرکز)، یک افزودنی، یک خاموش.
Object plansListBody() => paged([
      planJson(1, 'GOLD', 'پلن طلایی', 'CUSTOMER'),
      planJson(2, 'CENTER_START', 'پلن پایهٔ مرکز', 'CENTER', price: 900000),
      planJson(3, 'DRAFT_OLD', 'پلن خاموش', 'CUSTOMER', active: false),
      planJson(4, 'GOLD_BOOST', 'افزودنی طلایی', 'CUSTOMER', type: 'ADDON'),
    ]);

/// پاسخ ساخت پلن (POST).
Object createdPlanBody() => ok(planJson(99, 'PRO_TEST', 'پلن تست', 'CUSTOMER'));

_FakeAdapter _mount(WidgetTester tester, {Object Function()? catalog}) {
  final adapter = _FakeAdapter(
    {
      'admin/plan-catalog/': catalog ?? catalogBody,
      'admin/plans/': plansListBody,
    },
    postBody: createdPlanBody,
  );
  ApiClient().dio.httpClientAdapter = adapter;
  return adapter;
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: const CreatePlanWizardDialog()),
  ));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, int index, String value) async {
  await tester.enterText(find.byType(TextField).at(index), value);
  await tester.pump();
}

TextField _fieldAt(WidgetTester tester, int index) =>
    tester.widget<TextField>(find.byType(TextField).at(index));

/// مرحلهٔ ۱ را کامل و معتبر پر می‌کند (عنوان، کد، توضیح کوتاه).
Future<void> _fillBasics(WidgetTester tester,
    {String code = 'PRO_TEST'}) async {
  await _enter(tester, 0, 'پلن تست');
  await _enter(tester, 1, code);
  await _enter(tester, 2, 'توضیح کوتاه پلن');
  await tester.pumpAndSettle();
}

/// مرحلهٔ «مخاطب و مدت» — تعدادِ واحدِ مدت.
Future<void> _fillDuration(WidgetTester tester, {String value = '12'}) async {
  await _enter(tester, 0, value);
  await tester.pumpAndSettle();
}

/// مرحلهٔ «قیمت و سقف» — قیمت فروش و رتبهٔ ارتقاء.
Future<void> _fillPricing(WidgetTester tester) async {
  await _enter(tester, 0, '1200000');
  await _enter(tester, 3, '5');
  await tester.pumpAndSettle();
}

/// اطلاعات پایهٔ معتبر (مخاطب + مدت + قیمت) پر می‌شود؛ روی مرحلهٔ قیمت می‌ماند.
Future<void> _fillThroughPricing(WidgetTester tester) async {
  await _fillBasics(tester);
  await _next(tester);
  await _fillDuration(tester);
  await _next(tester);
  await _fillPricing(tester);
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.text('مرحله بعد'));
  await tester.pumpAndSettle();
}

Future<void> _prev(WidgetTester tester) async {
  await tester.tap(find.text('مرحله قبل'));
  await tester.pumpAndSettle();
}

Future<void> _goto(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await _next(tester);
  }
}

Future<void> _toggle(WidgetTester tester, int index) async {
  await tester.tap(find.byType(KitToggle).at(index));
  await tester.pumpAndSettle();
}

/// تا آخرین مرحله می‌رود و انتشار را می‌زند.
Future<void> _publish(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    if (tester.any(find.text('انتشار پلن'))) {
      await tester.tap(find.text('انتشار پلن'));
      await tester.pumpAndSettle();
      return;
    }
    await _next(tester);
  }
  throw StateError('به مرحلهٔ انتشار نرسیدیم');
}

/// تا رسیدن به مرحلهٔ «مخاطب و مدت» عقب می‌رود (تعداد مراحل با مخاطب عوض
/// می‌شود، پس شمارهٔ مرحله قابل فرض نیست).
Future<void> _toAudienceStep(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    if (tester.any(find.text('مخاطب پلن'))) return;
    await _prev(tester);
  }
  throw StateError('به مرحلهٔ مخاطب نرسیدیم');
}

/// مخاطب پلن را از تب‌های مرحلهٔ «مخاطب و مدت» عوض می‌کند.
Future<void> _setAudience(WidgetTester tester, String label) async {
  await _toAudienceStep(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// انتخاب مورد منبع در پنجرهٔ جستجو (دیگر دراپ‌داون نیست).
Future<void> _pickResource(WidgetTester tester, String label,
    {String? query}) async {
  await tester.tap(find.byKey(const ValueKey('content-picker')));
  await tester.pumpAndSettle();
  if (query != null) {
    await tester.enterText(
        find.byKey(const ValueKey('content-search')), query);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _pickScope(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButton<int>).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _addContent(WidgetTester tester) async {
  await tester.tap(find.text('افزودن'));
  await tester.pumpAndSettle();
}

/// اطلاعات معتبر + رسیدن به مرحلهٔ «دوره‌ها و آزمون‌ها» (مخاطب متقاضی).
Future<void> _toContentStep(WidgetTester tester) async {
  await _fillThroughPricing(tester);
  await _next(tester); // ویژگی‌ها
  await _next(tester); // محتوا
}

/// اطلاعات معتبر + رسیدن به مرحلهٔ «ویژگی‌ها» (مخاطب متقاضی).
Future<void> _toFeatureStep(WidgetTester tester) async {
  await _fillThroughPricing(tester);
  await _next(tester);
}

/// مسیر مخاطب مرکز/منطقه تا مرحلهٔ «ماژول‌ها».
Future<void> _toModuleStep(WidgetTester tester) async {
  await _fillBasics(tester);
  await _next(tester);
  await _setAudience(tester, 'مرکز');
  await _fillDuration(tester);
  await _next(tester);
  await _fillPricing(tester);
  await _next(tester);
}

/// مسیر پلن منطقه تا مرحلهٔ «ویژگی‌ها».
Future<void> _toRegionFeatureStep(WidgetTester tester) async {
  await _fillBasics(tester);
  await _next(tester);
  await _setAudience(tester, 'موسسه');
  await _fillDuration(tester);
  await _next(tester);
  await _fillPricing(tester);
  await _next(tester); // ماژول‌ها
  await _next(tester); // ویژگی‌ها
}

/// دیالوگ تقویم جلالی را باز و تأیید می‌کند (روز پیش‌فرض = امروز).
Future<void> _confirmDate(WidgetTester tester) async {
  expect(find.text('انتخاب تاریخ'), findsOneWidget);
  await tester.tap(find.text('تایید'));
  await tester.pumpAndSettle();
}

/// یکی از چرخ‌های تقویم را یک قلم جابه‌جا می‌کند؛ حرکت بی‌شتاب تا
/// اسنپِ FixedExtentScrollPhysics قطعی بماند.
Future<void> _nudgeWheel(WidgetTester tester, int index, double delta) async {
  final wheel = find.byType(ListWheelScrollView).at(index);
  final gesture = await tester.startGesture(tester.getCenter(wheel));
  await gesture.moveBy(Offset(0, delta));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

/// چرخ سال را N سال جلو (مثبت) یا عقب (منفی) می‌برد.
Future<void> _shiftYear(WidgetTester tester, int years) async {
  for (var i = 0; i < years.abs(); i++) {
    await _nudgeWheel(tester, 2, years > 0 ? -34 : 34);
  }
}

Map<String, dynamic> _payload(_FakeAdapter a) => a.created.last;

List<Map<String, dynamic>> _items(Map<String, dynamic> payload) =>
    (payload['items'] as List).cast<Map<String, dynamic>>();

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('فرم با دادهٔ نمونه باز نمی‌شود و مرحلهٔ ناقص رد نمی‌شود',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);

    expect(find.text('پلن تست'), findsNothing);
    expect(find.text('PRO-001'), findsNothing);
    for (final item in find.byType(TextField).evaluate()) {
      expect((item.widget as TextField).controller!.text, isEmpty);
    }

    await _next(tester);
    expect(find.text('عنوان پلن الزامی است'), findsOneWidget);
    // همان مرحله باز می‌ماند و درخواستی به سرور نمی‌رود.
    expect(find.text('کد پلن'), findsOneWidget);
    expect(adapter.created, isEmpty);
  });

  testWidgets('کد نامعتبر و کد تکراری منتشر نمی‌شوند', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);

    await _enter(tester, 0, 'پلن تست');
    await _enter(tester, 1, 'پلن کد');
    await _enter(tester, 2, 'توضیح کوتاه');
    await _next(tester);
    expect(find.textContaining('کد پلن باید لاتین'), findsOneWidget);

    await _enter(tester, 1, 'GOLD');
    await _next(tester);
    expect(find.textContaining('از قبل ثبت شده'), findsOneWidget);
    expect(find.text('عنوان پلن'), findsOneWidget);
    expect(adapter.created, isEmpty);
  });

  testWidgets('متقاضی مرحلهٔ ماژول ندارد؛ مرکز مرحلهٔ محتوا ندارد',
      (tester) async {
    _mount(tester);
    await _open(tester);

    // پیش‌فرض متقاضی است: هیچ‌جای مسیر «ماژول‌ها» ظاهر نمی‌شود.
    await _fillThroughPricing(tester);
    await _next(tester); // ویژگی‌ها
    expect(find.text('ماژول‌ها'), findsNothing);
    expect(find.text('ویژگی‌ها'), findsWidgets);
    await _next(tester);
    expect(find.text('مبنای پوشش'), findsOneWidget);

    // مرکز: همان جای خالی را «ماژول‌ها» می‌گیرد و محتوا حذف می‌شود.
    await _setAudience(tester, 'مرکز');
    await _goto(tester, 2); // قیمت، ماژول‌ها
    expect(find.text('ماژول‌ها'), findsWidgets);
    await _goto(tester, 2); // ویژگی، انتشار
    expect(find.text('مبنای پوشش'), findsNothing);
    expect(find.text('دوره‌ها و آزمون‌ها'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ماژول‌ها از رجیستری apps.py می‌آیند و ردیف بی‌رکورد فیلتر است',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toModuleStep(tester);

    expect(
        adapter.calls.any((p) => p.contains('admin/plan-catalog/')), isTrue);
    expect(adapter.calls.any((p) => p.contains('cloud/modules/')), isFalse);

    expect(find.text('همسان‌گزینی (matchmaking)'), findsOneWidget);
    expect(find.textContaining('۴ قابلیت'), findsOneWidget);
    // بدون رکورد CloudModule یا خاموش: فروختنش آیتم بی‌شناسه می‌سازد.
    expect(find.textContaining('فروشگاه (commerce)'), findsNothing);
    expect(find.textContaining('فضای ابری (cloud)'), findsNothing);
    // تنها همان یک ردیف انتخاب‌پذیر است.
    expect(find.byType(KitToggle), findsNWidgets(1));
  });

  testWidgets('ماژولِ نخریدهٔ موسسه فهرست می‌شود ولی انتخاب نمی‌شود',
      (tester) async {
    final adapter = _mount(tester, catalog: vetoedCatalogBody);
    await _open(tester);
    await _toModuleStep(tester);

    // ردیف حذف نشده؛ دلیلش فارسی در ادامهٔ زیرعنوان خوانده می‌شود
    expect(find.text('تیکت (tickets)'), findsOneWidget);
    expect(find.textContaining('موسسه این ماژول را نخریده است'), findsOneWidget);

    await _toggle(tester, 0); // همسان‌گزینی: مجاز
    await _toggle(tester, 1); // تیکت: وتوی منطقه
    expect(find.byType(KitToggle).at(1), findsOneWidget);
    await _publish(tester);

    final modules = _items(_payload(adapter))
        .where((i) => i['item_type'] == 'MODULE')
        .toList();
    expect(modules.map((i) => i['module']), [7]);
  });

  testWidgets('قابلیتِ نخریدهٔ موسسه سهمیه نمی‌گیرد و به پلن نمی‌رود',
      (tester) async {
    final adapter = _mount(tester, catalog: vetoedCatalogBody);
    await _open(tester);
    await _toModuleStep(tester);
    await _next(tester); // ویژگی‌های پلن مرکز

    expect(find.text('فضای مرکز (cloud.storage_gb)'), findsOneWidget);
    expect(find.text('موسسه این قابلیت را نخریده است'), findsOneWidget);
    // ردیف وتو‌شده سهمیه‌ای نمی‌گیرد: فقط سوییچِ مجاز فیلد عددی دارد
    expect(find.byType(TextField), findsNWidgets(1));

    await _toggle(tester, 0); // فضای مرکز: وتوی منطقه
    await _toggle(tester, 1); // تعداد کاربر: مجاز
    await _enter(tester, 0, '5');
    await _publish(tester);

    final features = _items(_payload(adapter))
        .where((i) => i['item_type'] == 'FEATURE')
        .toList();
    expect(features.map((i) => i['feature']), [7]);
  });

  testWidgets('آیتم ماژول با شناسهٔ رجیستری به سرور می‌رسد', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toModuleStep(tester);

    await _toggle(tester, 0); // ماژول همسان‌گزینی
    await _publish(tester);

    final items = _items(_payload(adapter));
    final module =
        items.firstWhere((i) => i['item_type'] == 'MODULE');
    expect(module['module'], 7);
    expect(module['value_boolean'], isTrue);
    expect(items.any((i) => i['item_type'] == 'COURSE'), isFalse);
  });

  testWidgets('با بازگشت به متقاضی، ماژول انتخاب‌شده در پلن نمی‌ماند',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toModuleStep(tester);
    await _toggle(tester, 0); // یک ماژول برای مرکز
    await _setAudience(tester, 'متقاضی');

    await _goto(tester, 3); // قیمت، ویژگی، محتوا
    await _pickResource(tester, 'دورهٔ آشنایی');
    await _addContent(tester);
    await _publish(tester);

    final payload = _payload(adapter);
    expect(payload['audience_type'], 'CUSTOMER');
    final items = _items(payload);
    expect(items.any((i) => i['item_type'] == 'MODULE'), isFalse);
    expect(items.firstWhere((i) => i['item_type'] == 'COURSE')['resource_id'],
        21);
  });

  testWidgets('واحد نامحدود تعداد را قفل و تمدید خودکار را می‌بندد',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _fillBasics(tester);
    await _next(tester);

    await tester.tap(find.text('نامحدود'));
    await tester.pumpAndSettle();
    expect(_fieldAt(tester, 0).enabled, isFalse);

    await _next(tester);
    await _fillPricing(tester);
    expect(
        find.text('فقط روی پلنِ قابل تمدید با تاریخ پایان.'), findsOneWidget);
    // روشن‌کردن هم بی‌اثر است؛ سرور باید false ببیند.
    await _toggle(tester, 2);

    await _next(tester); // ویژگی‌ها
    await _toggle(tester, 0);
    await _enter(tester, 0, '10');
    await _publish(tester);

    final payload = _payload(adapter);
    expect(payload['duration_unit'], 'UNLIMITED');
    expect(payload['auto_renew_allowed'], isFalse);
  });

  testWidgets('رتبهٔ ارتقاء فقط با «اجازهٔ ارتقاء» لازم و فعال است',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _fillBasics(tester);
    await _next(tester);
    await _fillDuration(tester);
    await _next(tester);
    await _enter(tester, 0, '500000');

    await _next(tester);
    expect(find.text('رتبهٔ ارتقاء الزامی است'), findsOneWidget);

    await _toggle(tester, 1); // اجازهٔ ارتقاء خاموش
    expect(_fieldAt(tester, 3).enabled, isFalse);
    await _next(tester); // ویژگی‌ها

    await _toggle(tester, 0);
    await _enter(tester, 0, '30');
    await _publish(tester);

    final payload = _payload(adapter);
    expect(payload['upgrade_rank'], 0);
    expect(payload['upgrade_allowed'], isFalse);
  });

  testWidgets('افزودنی پلن پایه را از فهرست واقعیِ هم‌مخاطب برمی‌دارد',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _fillBasics(tester);
    await tester.tap(find.text('افزوده'));
    await tester.pumpAndSettle();
    expect(find.textContaining('پلن‌های پایهٔ مجاز را انتخاب کنید'),
        findsOneWidget);

    await _next(tester);
    await _fillDuration(tester);
    await _next(tester);
    await _fillPricing(tester);
    await _goto(tester, 3); // ماژول ندارد: ویژگی، محتوا، انتشار

    expect(find.text('پلن‌های پایهٔ مجاز'), findsOneWidget);
    expect(find.text('پلن طلایی (GOLD)'), findsOneWidget);
    // مخاطب دیگر، افزودنی و پلن خاموش پایه نمی‌شوند.
    expect(find.textContaining('CENTER_START'), findsNothing);
    expect(find.textContaining('DRAFT_OLD'), findsNothing);
    expect(find.textContaining('GOLD_BOOST'), findsNothing);

    await _next(tester);
    expect(find.textContaining('دست‌کم یک پلن پایه'), findsOneWidget);
    expect(adapter.created, isEmpty);

    await _toggle(tester, 3); // سوییچ پلن GOLD
    await _publish(tester);

    final compat = _payload(adapter)['compatibility_rules'] as Map;
    expect(compat['allowed_base_plans'], ['GOLD']);
    expect(compat['audience_type'], 'CUSTOMER');
  });

  testWidgets('پنجرهٔ فروش معکوس رد و پنجرهٔ درست به سرور می‌رسد',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toContentStep(tester);
    await _pickResource(tester, 'دورهٔ آشنایی');
    await _addContent(tester);
    await _next(tester); // انتشار

    expect(find.text('بدون محدودیت'), findsNWidgets(2));

    // پایان = امروز؛ شروع یک سال جلوتر → پنجرهٔ معکوس.
    await tester.tap(find.byKey(const ValueKey('sale-end')));
    await tester.pumpAndSettle();
    await _confirmDate(tester);
    await tester.tap(find.byKey(const ValueKey('sale-start')));
    await tester.pumpAndSettle();
    await _shiftYear(tester, 1);
    await _confirmDate(tester);

    await _next(tester);
    expect(find.text('پایان فروش باید بعد از شروع فروش باشد'), findsOneWidget);
    expect(adapter.created, isEmpty);

    await tester.tap(find.byKey(const ValueKey('sale-start')));
    await tester.pumpAndSettle();
    await _shiftYear(tester, -1);
    await _confirmDate(tester);
    await _publish(tester);

    final payload = _payload(adapter);
    final start = DateTime.parse(payload['starts_at'] as String);
    final end = DateTime.parse(payload['ends_at'] as String);
    expect(start.isBefore(end), isTrue);
    // شروع به ابتدای روز و پایان به انتهای روز نرمال می‌شود.
    expect(start.hour, 0);
    expect(end.hour, 23);
    expect(payload['is_public'], isTrue);
    expect(payload['is_featured'], isFalse);
  });

  testWidgets('کاتالوگ محتوا از همان پاسخ دامنه‌محور می‌آید', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toContentStep(tester);

    expect(find.text('مبنای پوشش'), findsOneWidget);
    expect(find.text('شناسهٔ دوره'), findsNothing);
    expect(
        adapter.calls.where((p) => p.contains('admin/plan-catalog/')).length,
        1);
    // فهرست عمومی دوره‌ها میان‌بر staff دارد؛ فرم پلن نباید از آن بخواند.
    expect(adapter.calls.any((p) => p.contains('course/')), isFalse);
    expect(adapter.calls.any((p) => p.contains('personality-tests/')), isFalse);
    // ردیف‌های دامنه‌ایِ همان پاسخ در انتخاب‌گر نشانه می‌روند
    await tester.tap(find.byKey(const ValueKey('content-picker')));
    await tester.pumpAndSettle();
    expect(find.text('دورهٔ آشنایی'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('انتخاب‌گر دوره با جستجو فیلتر می‌شود', (tester) async {
    _mount(tester);
    await _open(tester);
    await _toContentStep(tester);

    await tester.tap(find.byKey(const ValueKey('content-picker')));
    await tester.pumpAndSettle();
    expect(find.text('انتخاب دوره — یک دورهٔ مشخص'), findsOneWidget);
    expect(find.text('۲ مورد'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));

    await tester.enterText(
        find.byKey(const ValueKey('content-search')), 'پیشرفته');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('۱ از ۲ مورد'), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('content-search')), 'هیچ');
    await tester.pumpAndSettle();
    expect(find.text('موردی با این نام پیدا نشد'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);

    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    // بی‌خیال شدن پنجره انتخابی نمی‌نویسد.
    expect(find.text('جستجو و انتخاب…'), findsOneWidget);
  });

  testWidgets('جستجوی نوع آزمون بزرگ‌وحروفیِ نامحساس است', (tester) async {
    _mount(tester);
    await _open(tester);
    await _toContentStep(tester);
    await tester.tap(find.text('آزمون'));
    await tester.pumpAndSettle();
    await _pickScope(tester, 'همهٔ آزمون‌های یک نوع');

    await _pickResource(tester, 'NEO', query: 'ne');
    // با جستجو فقط گزینهٔ هم‌نام می‌ماند و همان انتخاب می‌شود.
    expect(find.text('یک دورهٔ مشخص'), findsNothing);
    await _addContent(tester);
    expect(find.textContaining('همهٔ آزمون‌های یک نوع — NEO'), findsOneWidget);
  });

  testWidgets('دوره موردی/دسته‌ای و آزمون موردی/نوعی به آیتم پلن تبدیل می‌شوند',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toContentStep(tester);

    await _pickResource(tester, 'دورهٔ آشنایی');
    await _addContent(tester);

    await _pickScope(tester, 'همهٔ دوره‌های یک دسته');
    await _pickResource(tester, 'مهارت نرم');
    await _addContent(tester);

    await tester.tap(find.text('آزمون'));
    await tester.pumpAndSettle();
    await _pickResource(tester, 'نئون کوتاه (NEO)');
    await _addContent(tester);

    await _pickScope(tester, 'همهٔ آزمون‌های یک نوع');
    await _pickResource(tester, 'CATTELL');
    await _addContent(tester);

    // چیپ‌ها نام می‌برند، نه شناسه
    expect(find.textContaining('مهارت نرم'), findsWidgets);
    await _publish(tester);

    final items = _items(_payload(adapter));
    expect(
      items.firstWhere((i) => i['resource_id'] == 21),
      {
        'item_type': 'COURSE',
        'resource_type': 'course',
        'resource_id': 21,
        'access_lifetime': 'SUBSCRIPTION',
        'is_active': true,
      },
    );
    expect(
      items.firstWhere((i) => i['resource_type'] == 'course_category'),
      {
        'item_type': 'COURSE',
        'resource_type': 'course_category',
        'resource_id': 31,
        'access_lifetime': 'SUBSCRIPTION',
        'is_active': true,
      },
    );
    expect(
      items.firstWhere((i) => i['resource_type'] == 'test'),
      {
        'item_type': 'TEST',
        'resource_type': 'test',
        'resource_id': 61,
        'access_lifetime': 'SUBSCRIPTION',
        'is_active': true,
      },
    );
    final byType = items.firstWhere((i) => i['resource_type'] == 'exam_type');
    expect(byType['item_type'], 'TEST');
    expect(byType['value_text'], 'CATTELL');
    expect(byType.containsKey('resource_id'), isFalse);
  });

  testWidgets('بدون انتخاب و مورد تکراری رد می‌شوند', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toContentStep(tester);

    await _addContent(tester);
    expect(find.text('یک مورد از فهرست انتخاب کنید'), findsOneWidget);

    await _pickResource(tester, 'دورهٔ آشنایی');
    await _addContent(tester);
    await _pickResource(tester, 'دورهٔ آشنایی');
    await _addContent(tester);
    expect(find.text('این مورد قبلاً اضافه شده است'), findsOneWidget);
    expect(adapter.created, isEmpty);
  });

  testWidgets('پاک کردن انتخاب، موردِ قبلی را از اینپوت بیرون می‌کند',
      (tester) async {
    _mount(tester);
    await _open(tester);
    await _toContentStep(tester);

    await _pickResource(tester, 'دورهٔ پیشرفته');
    expect(find.text('دورهٔ پیشرفته'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('content-clear')));
    await tester.pumpAndSettle();
    expect(find.text('جستجو و انتخاب…'), findsOneWidget);

    await _addContent(tester);
    expect(find.text('یک مورد از فهرست انتخاب کنید'), findsOneWidget);
  });

  testWidgets('قابلیت‌ها فقط در دامنهٔ مخاطب پلن فهرست می‌شوند',
      (tester) async {
    _mount(tester);
    await _open(tester);
    await _toFeatureStep(tester);

    expect(find.textContaining('جستجوی هوشمند'), findsOneWidget);
    expect(find.text('هر ۳ روز یک بار'), findsOneWidget);
    expect(find.textContaining('فضای مرکز'), findsNothing);

    await _setAudience(tester, 'مرکز');
    await _goto(tester, 3); // قیمت، ماژول، ویژگی

    expect(find.textContaining('فضای مرکز'), findsOneWidget);
    expect(find.textContaining('جستجوی هوشمند'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('سهمیهٔ عددی و تمدید خودکار به سرور می‌رسد', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _fillThroughPricing(tester);

    await _toggle(tester, 2); // تمدید خودکار
    await _next(tester); // ویژگی‌ها
    await _toggle(tester, 0);

    // سهمیهٔ خالی مرحله را رد می‌کند.
    await _next(tester);
    expect(find.textContaining('سهمیهٔ «جستجوی هوشمند» الزامی است'),
        findsOneWidget);
    await _enter(tester, 0, '25');

    await _publish(tester);

    final payload = _payload(adapter);
    expect(payload['auto_renew_allowed'], isTrue);
    expect(payload['duration_value'], 12);
    expect(payload['price'], 1200000);
    expect(payload['original_price'], 1200000);
    expect(payload['purchase_limit'], isNull);
    expect(payload['audience_type'], 'CUSTOMER');
    final items = _items(payload);
    expect(items.any((i) => i['item_type'] == 'MODULE'), isFalse);
    final feature = items.firstWhere((i) => i['item_type'] == 'FEATURE');
    expect(feature['feature'], 5);
    expect(feature['value_number'], 25);
    expect(feature['is_unlimited'], isFalse);
  });

  testWidgets('«بدون سقف» جای سهمیه را می‌گیرد', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toFeatureStep(tester);

    await _toggle(tester, 0);
    await tester.tap(find.text('بدون سقف'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    await _publish(tester);

    final feature = _items(_payload(adapter))
        .firstWhere((i) => i['item_type'] == 'FEATURE');
    expect(feature['is_unlimited'], isTrue);
    expect(feature.containsKey('value_number'), isFalse);
    expect(feature['value_boolean'], isNot(true));
  });

  testWidgets('پلن بدون آیتم منتشر نمی‌شود', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toFeatureStep(tester);
    await _goto(tester, 2); // محتوا، انتشار

    await _next(tester);
    expect(find.textContaining('هیچ ماژول، قابلیت یا محتوایی'), findsOneWidget);
    expect(adapter.created, isEmpty);
  });

  testWidgets('سقف ظرفیتی با عدد پر می‌شود، نه با کلید بولی', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toModuleStep(tester); // مرکز، روی مرحلهٔ ماژول‌ها
    await _next(tester); // ویژگی‌ها

    // ردیف‌ها: فضای مرکز (شمارشی)، تعداد کاربر (سقف بدون شمارش)
    expect(find.textContaining('سقف · کاربر · بدون شمارش مصرف'), findsOneWidget);
    await _toggle(tester, 1);
    await _enter(tester, 1, '3');
    await _publish(tester);

    final seat = _items(_payload(adapter))
        .firstWhere((i) => i['feature'] == 7);
    expect(seat['value_number'], 3);
    expect(seat.containsKey('value_boolean'), isFalse);
    expect(seat['reset_type'], 'NONE');
  });

  testWidgets('سقف خالی مرحلهٔ مرکز را رد می‌کند', (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toModuleStep(tester);
    await _next(tester);

    await _toggle(tester, 1);
    await _enter(tester, 0, '50'); // فضای مرکز پر، سقف کاربر خالی
    await _next(tester);
    expect(find.textContaining('سقف «تعداد کاربر» الزامی است'), findsOneWidget);
    expect(adapter.created, isEmpty);
  });

  testWidgets('پلن موسسه سهمیهٔ مراکز را به‌صورت استخر می‌خرد',
      (tester) async {
    final adapter = _mount(tester);
    await _open(tester);
    await _toRegionFeatureStep(tester);

    expect(find.textContaining('جستجوی هوشمند'), findsOneWidget);
    expect(find.textContaining('استخر سهمیهٔ مراکز'), findsWidgets);
    expect(find.textContaining('تعداد مرکز'), findsOneWidget);

    // چهار ردیف از ارتفاع دیالوگ بیرون می‌زنند؛ اول ردیف را به دید بیاور.
    final poolToggle = find.byType(KitToggle).first;
    await tester.ensureVisible(poolToggle);
    await tester.pumpAndSettle();
    await tester.tap(poolToggle);
    await tester.pumpAndSettle();
    await _enter(tester, 0, '40');
    await _publish(tester);

    final payload = _payload(adapter);
    expect(payload['audience_type'], 'REGION');
    final pool = _items(payload).firstWhere((i) => i['feature'] == 5);
    expect(pool['value_number'], 40);
    expect(pool['reset_type'], 'MONTHLY');
  });
}
