// test/plan_audience_domain_rule_test.dart
//
// قاعدهٔ دامنهٔ پلن — «هر مرکز و منطقه مال خودش را می‌بیند» و
// «اشتراک مرکز و منطقه فقط از مدیریت کل ساخته می‌شود»:
// • مدل پلن center_id/region_id سرور را می‌خواند (null یعنی سراسری) و
//   صفحهٔ «مدیریت پلن‌ها» همان را به‌عنوان دامنه نمایش می‌دهد؛
// • هر درخواست ادمینِ پلن (فهرست، جزئیات، ساخت، ویرایش، کاتالوگ) دامنهٔ نشست
//   را می‌برد؛ سرور خواندن بی‌دامنه را ۴۰۳ می‌کند؛
// • ویزارد ایجاد پلن در دامنهٔ مرکز/منطقه فقط مخاطب «متقاضی» را می‌گذارد و
//   دلیلش را اعلام می‌کند؛ در مدیریت کل (center=-1، region=0) هر سه مخاطب هست؛
// • همان قاعده در بک‌اند هم الزامی است — قرارداد Django↔Flutter با guard بسته
//   می‌شود تا فرم و سرور روزی از هم دور نیفتند.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/create_plan_wizard_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes);

  final Map<String, Object Function()> routes;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    for (final entry in routes.entries) {
      if (o.path.contains(entry.key)) return _json(entry.value());
    }
    return _json(ok(const {}));
  }

  ResponseBody _json(Object body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Object ok(Object data) => {
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': data,
};

Object paged(List<Map<String, dynamic>> rows) => ok({
  'results': rows,
  'count': rows.length,
  'total_pages': 1,
  'current_page': 1,
  'has_next': false,
  'has_previous': false,
});

/// پلن‌های سه دامنه: سراسری، مرکز ۷، منطقه ۳.
final List<Map<String, dynamic>> _planRows = [
  {
    'id': 1,
    'code': 'GLOBAL_GOLD',
    'title': 'پلن سراسری',
    'plan_type': 'SUBSCRIPTION',
    'audience_type': 'CUSTOMER',
    'price': 100000,
    'is_active': true,
    'items': const [],
  },
  {
    'id': 2,
    'code': 'CENTER_START',
    'title': 'پلن مرکز',
    'plan_type': 'SUBSCRIPTION',
    'audience_type': 'CENTER',
    'center_id': 7,
    'price': 900000,
    'is_active': true,
    'items': const [],
  },
  {
    'id': 3,
    'code': 'REGION_POOL',
    'title': 'پلن موسسه',
    'plan_type': 'ADDON',
    'audience_type': 'REGION',
    'region_id': 3,
    'price': 500000,
    'is_active': true,
    'items': const [],
  },
];

Object plansListBody() => paged(_planRows);

void _mountApi() {
  ApiClient().dio.httpClientAdapter = _FakeAdapter({
    'admin/plans/': plansListBody,
  });
}

/// ویزارد را با دامنهٔ نشست داده‌شده باز می‌کند و به مرحلهٔ «مخاطب و مدت»
/// می‌رساند (بعد از پر کردن اطلاعات پایهٔ معتبر).
Future<void> _openAtAudience(
  WidgetTester tester,
  int centerId,
  int regionId,
) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  _mountApi();

  final center = CenterProvider()
    ..setCenter(centerId: centerId, regionId: regionId);
  await tester.pumpWidget(
    ChangeNotifierProvider<CenterProvider>.value(
      value: center,
      child: const MaterialApp(home: Scaffold(body: CreatePlanWizardDialog())),
    ),
  );
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField).at(0), 'پلن تست');
  await tester.enterText(find.byType(TextField).at(1), 'DOMAIN_TEST');
  await tester.enterText(find.byType(TextField).at(2), 'توضیح کوتاه پلن');
  await tester.pumpAndSettle();
  await tester.tap(find.text('مرحله بعد'));
  await tester.pumpAndSettle();
}

String _flat(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

/// بی‌تفاوت به شکست‌خط‌های `dart format`؛ برای قراردادهایی که فقط «این فراخوان
/// با این آرگومان‌ها نوشته شده» را می‌سنجند، فاصله‌ها معنا ندارند.
String _tight(String s) => s.replaceAll(RegExp(r'\s+'), '');

bool _calls(String source, String call) => _tight(source).contains(_tight(call));

/// منبع بک‌اندِ همین قرارداد، نسبت به ریشهٔ پکیج فلوتر.
final File _serializerFile = File('../subscriptions/api/serializers.py');
final File _wizardFile = File(
  'lib/app/pages/customer/plans/create_plan_wizard_view.dart',
);
final File _plansPageFile = File(
  'lib/app/pages/customer/plans_management_view.dart',
);
final File _dialogsFile = File(
  'lib/app/pages/customer/plans/plans_admin_dialogs.dart',
);
final File _adminServiceFile = File(
  'lib/app/services/services/commerce/subscription_admin_service.dart',
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('دامنهٔ پلن در مدل و نمایش', () {
    test('center_id/region_id خوانده می‌شوند؛ نبودشان یعنی سراسری', () {
      final global = PlanModel.fromJson({
        'id': 1,
        'code': 'GLOBAL_GOLD',
        'title': 'پلن سراسری',
        'audience_type': 'CUSTOMER',
      });
      expect(global.centerId, isNull);
      expect(global.regionId, isNull);

      final byCenter = PlanModel.fromJson(_planRows[1]);
      expect(byCenter.centerId, 7);
      expect(byCenter.regionId, isNull);

      final byRegion = PlanModel.fromJson(_planRows[2]);
      expect(byRegion.regionId, 3);
      expect(byRegion.centerId, isNull);
    });

    test('برچسب دامنه از همین دو ستون در مدل ساخته می‌شود', () {
      expect(PlanModel.fromJson(_planRows[0]).domainLabel, 'سراسری');
      expect(PlanModel.fromJson(_planRows[1]).domainLabel, 'مرکز 7');
      expect(PlanModel.fromJson(_planRows[2]).domainLabel, 'موسسه 3');
    });

    test('سرویس پلن دامنهٔ نشست را روی سیم می‌فرستد', () {
      final service = _flat(_adminServiceFile.readAsStringSync());
      expect(service, contains('Future<List<PlanModel>> listPlans'));
      expect(service, contains('Future<Map<String, dynamic>> planCatalog'));
      expect(service, contains('Future<PlanModel> createPlan'));
      expect(service, contains('Future<PlanModel> updatePlan'));
      // هر چهار متد دو کلید دامنه را می‌برند (query برای GET، بدنه برای نوشتن).
      expect('center_id'.allMatches(service).length, greaterThan(3));
      expect('region_id'.allMatches(service).length, greaterThan(3));

      final page = _flat(_plansPageFile.readAsStringSync());
      expect(page, contains('Provider.of<CenterProvider?>(context'));
      expect(page, contains('listPlans('));

      // سرور خواندن ادمینِ بی‌دامنه را ۴۰۳ می‌کند، پس دیالوگ «جزئیات پلن» هم
      // باید دامنهٔ نشست را روی همان endpoint بگذارد.
      final details = _flat(_dialogsFile.readAsStringSync());
      expect(details, contains('Provider.of<CenterProvider?>(context'));
      expect(
        _calls(
          _dialogsFile.readAsStringSync(),
          // بی‌پارانتز بسته: `dart format` آرگومان‌ها را با کامای انتهایی می‌شکند.
          'planDetail(widget.planId, centerId: center?.centerId, '
              'regionId: center?.regionId',
        ),
        isTrue,
        reason: 'planDetail باید دامنهٔ نشست را ببرد',
      );
    });
    test('نمایش پلن‌ها (کارت، جزئیات و کپی) همان دامنه را می‌گویند', () {
      final page = _flat(_plansPageFile.readAsStringSync());
      expect(page, contains('domain: p.domainLabel'));
      // کارت صفحه دامنه را می‌گوید؛ ردیف‌های «جزئیات» به دیالوگ رفته‌اند.
      expect(page, contains(r'دامنه: ${plan.domain}'));

      final dialogs = _flat(_dialogsFile.readAsStringSync());
      // دیالوگ جزئیات همان دامنهٔ مدل را می‌گوید، نه چیز دیگری.
      expect(
        dialogs,
        contains("label: 'دامنه', value: KitValueText(p.domainLabel)"),
      );
      // کپی در دامنهٔ غیرکل، مخاطب سازمانی را نمی‌فرستد.
      expect(dialogs, contains("!center.isGlobalScope"));
      expect(dialogs, contains("const ['CENTER', 'REGION']"));
      expect(dialogs, contains('فقط از «مدیریت کل» ساخته می‌شود'));
    });
  });

  group('مخاطبِ مجاز در ویزارد', () {
    testWidgets('مدیریت کل هر سه مخاطب را می‌بیند', (tester) async {
      await _openAtAudience(tester, -1, 0);
      expect(find.text('مخاطب پلن'), findsOneWidget);
      expect(find.text('متقاضی'), findsOneWidget);
      expect(find.text('مرکز'), findsOneWidget);
      expect(find.text('موسسه'), findsOneWidget);
      expect(
        find.textContaining('فقط از «مدیریت کل» ساخته می‌شود'),
        findsNothing,
      );
    });

    testWidgets('دامنهٔ مرکز فقط «متقاضی» را می‌گذارد و دلیل را می‌گوید', (
      tester,
    ) async {
      await _openAtAudience(tester, 7, 2);
      expect(find.text('مخاطب پلن'), findsOneWidget);
      expect(find.text('متقاضی'), findsOneWidget);
      expect(find.text('مرکز'), findsNothing);
      expect(find.text('موسسه'), findsNothing);
      expect(
        find.textContaining('فقط از «مدیریت کل» ساخته می‌شود'),
        findsOneWidget,
      );
    });

    testWidgets('دامنهٔ موسسه هم فقط «متقاضی» را می‌گذارد', (tester) async {
      await _openAtAudience(tester, -1, 3);
      expect(find.text('مخاطب پلن'), findsOneWidget);
      expect(find.text('متقاضی'), findsOneWidget);
      expect(find.text('مرکز'), findsNothing);
      expect(find.text('موسسه'), findsNothing);
    });

    test('فهرست مخاطب‌ها از isGlobalScope همین سرور می‌آید', () {
      final source = _flat(_wizardFile.readAsStringSync());
      expect(source, contains('Provider.of<CenterProvider?>(context'));
      expect(source, contains('center.isGlobalScope'));
      expect(source, contains(': const [0];'));
    });
  });

  test('بک‌اند هم همان قاعده را الزام می‌کند (قرارداد دوزبانه)', () {
    final source = _flat(_serializerFile.readAsStringSync());
    expect(source, contains('AudienceType.CENTER, AudienceType.REGION'));
    expect(source, contains('not is_global(request)'));
    expect(source, contains('مدیریت کل'));
  });
}
