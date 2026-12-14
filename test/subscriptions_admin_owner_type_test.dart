// test/subscriptions_admin_owner_type_test.dart
//
// دامنهٔ کل («مدیریت کل» با center=-1، region=0) فقط اشتراک‌های سازمانی را
// می‌گیرد؛ پس جدول باید مرکز را از منطقه جدا بگوید. قبلاً نوع مالک دوتایی
// بود (`ownerType == 'center'`)، بنابراین ردیف منطقه با برچسب «کاربر» می‌آمد
// و فیلتر «مرکز» هم آن را نمی‌گرفت.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscriptions_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async => ResponseBody.fromString(
    jsonEncode({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': {
        'results': rows,
        'count': rows.length,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      },
    }),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _row({
  required int id,
  required String ownerType,
  required String ownerName,
}) => {
  'id': id,
  'plan': 1,
  'plan_code': 'PRO',
  'plan_title': 'طلایی',
  'owner_type': ownerType,
  'owner_id': id,
  'owner_name': ownerName,
  'status': 'ACTIVE',
  'starts_at': '2026-10-01T10:00:00Z',
  'ends_at': '2026-11-01T10:00:00Z',
  'remaining_days': 26,
  'price_paid': 1200000,
  'addons_count': 0,
};

Future<void> _mount(
  WidgetTester tester,
  List<Map<String, dynamic>> rows,
) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  ApiClient().dio.httpClientAdapter = _FakeAdapter(rows);
  final center = CenterProvider()..setCenter(centerId: -1, regionId: 0);
  await tester.pumpWidget(
    ChangeNotifierProvider<CenterProvider>.value(
      value: center,
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SubscriptionsAdminView(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _choose(
  WidgetTester tester,
  String buttonLabel,
  String option,
) async {
  await tester.tap(find.text(buttonLabel).first);
  await tester.pumpAndSettle();
  final item = find.widgetWithText(DropdownMenuItem<String>, option).last;
  // ضربه روی سطرِ InkWell (نه خود DropdownMenuItem): نقطهٔ وسط آیتم روی
  // متن نمی‌افتد و hit-test آن را رد می‌کند، اما رخداد را همان سطر می‌گیرد.
  await tester.tap(
    find.ancestor(of: item, matching: find.byType(InkWell)).last,
  );
  await tester.pumpAndSettle();
  expect(find.widgetWithText(DropdownMenuItem<String>, option), findsNothing);
}

void main() {
  setUpAll(_loadVazirmatn);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  final rows = [
    _row(id: 11, ownerType: 'center', ownerName: 'مرکز آریا'),
    _row(id: 7, ownerType: 'region', ownerName: 'موسسهٔ دو'),
    _row(id: 5, ownerType: 'customer', ownerName: 'مریم رضایی'),
    _row(id: 3, ownerType: 'user', ownerName: 'سهیل کریمی'),
  ];

  testWidgets('هر چهار نوع مالک برچسب خودش را می‌گیرد', (tester) async {
    await _mount(tester, rows);

    expect(find.text('مرکز آریا'), findsOneWidget);
    expect(find.text('موسسهٔ دو'), findsOneWidget);
    // برچسب نوع: region نباید «کاربر» خوانده شود
    expect(find.text('مرکز'), findsOneWidget);
    expect(find.text('موسسه'), findsOneWidget);
    expect(find.text('مشتری'), findsOneWidget);
    expect(find.text('کاربر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('فیلتر «موسسه» همان یک ردیف سازمانی را نگه می‌دارد', (
    tester,
  ) async {
    await _mount(tester, rows);

    await _choose(tester, 'نوع: همه', 'موسسه');
    expect(find.text('موسسهٔ دو'), findsOneWidget);
    expect(find.text('مرکز آریا'), findsNothing);
    expect(find.text('مریم رضایی'), findsNothing);
    expect(find.text('سهیل کریمی'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('فیلتر «مرکز» ردیف موسسه را قاطی نمی‌کند', (tester) async {
    await _mount(tester, rows);

    await _choose(tester, 'نوع: همه', 'مرکز');
    expect(find.text('مرکز آریا'), findsOneWidget);
    expect(find.text('موسسهٔ دو'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
