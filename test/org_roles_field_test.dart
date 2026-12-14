// test/org_roles_field_test.dart
/*
 * بخش «نقش‌های این سازمان» در دیالوگ مرکز و موسسه + کانال دامنهٔ RoleService.
 *
 * چهار چیزی که این تست قفل می‌کند:
 * ۱) کانال دامنه: نشست = center_id/region_id خودِ کاربر و مقصد = for_*؛
 *    بی‌مقصد هیچ for_ای ارسال نمی‌شود (سازگاری با صفحهٔ مدیریت نقش‌ها).
 * ۲) نمایش فقط نقش‌های همین دامنه است و هرگز در حالت لود گیر نمی‌کند:
 *    پاسخ موفق → تراشه‌ها، لیست خالی → بنر «هنوز نقشی ندارد»،
 *    ۴۰۳ → بنر خطای فارسی + «تلاش دوباره» (همان کلاس باگی که در بخش
 *    گردش‌کار مرکز دیده می‌شد).
 * ۳) فرم ایجاد/ویرایش نقش، نشست را از CenterProvider و مقصد را از دامنهٔ
 *    override می‌فرستد — یعنی ذخیره «برای همان مرکز/موسسهٔ انتخابی».
 * ۴) هر دو دیالوگ دامنهٔ خودِ رکورد را به بخش نقش‌ها می‌دهند و آن فقط در
 *    حالت ویرایش ساخته می‌شود (پیش از ایجاد شناسه‌ای برای نسبت دادن نیست).
 */

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_roles_field.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';

/// سرویس پشت تست، خواندن توکن را از FlutterSecureStorage انجام می‌دهد؛ بدون
/// این ماک، await در بدنهٔ testWidgets تا تایم‌اوت معلق می‌ماند.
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

class _Requested {
  _Requested(this.method, this.path, this.query);

  final String method;
  final String path;
  final Map<String, String> query;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.reply, this.sink);

  final ResponseBody Function(RequestOptions options) reply;
  final List<_Requested> sink;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sink.add(_Requested(options.method, options.path, options.uri.queryParameters));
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

/// یک نقشِ دامنهٔ مرکز، همان شکلی که /access/roles/ برمی‌گرداند.
const _centerRoleRow = {
  'id': 5,
  'name': 'منشی مرکز',
  'code': 'SEC',
  'is_active': true,
  'set_center': false,
  'created_at': '2026-01-01T00:00:00Z',
};

Map<String, dynamic> _rolesPayload(List<dynamic> rows) => {
  'results': rows,
  'count': rows.length,
  'total_pages': 1,
  'current_page': 1,
  'has_next': false,
  'has_previous': false,
};

/// منبع دیالوگ با فاصله‌های خط‌چین حذف‌شده — گاردها به indent وابسته نمانند.
String _flat(String source) => source.replaceAll(RegExp(r'\s+'), ' ');

/// بدنهٔ تابع `_buildRolesField` (تا شروع متد بعدی) تا گاردها فقط بخش
/// نقش‌ها را بسنجند، نه شبیه‌شان در بخش گردش‌کار.
String _rolesBuilder(String path) {
  final src = File(path).readAsStringSync();
  final start = src.indexOf('Widget _buildRolesField()');
  expect(start, greaterThan(0), reason: '$path باید _buildRolesField داشته باشد');
  final next = src.indexOf('Widget _sw(', start);
  return _flat(src.substring(start, next > start ? next : src.length));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<_Requested> sent;

  setUpAll(_loadVazirmatn);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    sent = <_Requested>[];
  });

  void serve(ResponseBody Function(RequestOptions o) reply) {
    ApiClient().dio.httpClientAdapter = _FakeAdapter(reply, sent);
  }

  Future<void> pumpField(
    WidgetTester tester, {
    required int centerId,
    required int regionId,
    int requesterCenterId = -1,
    int requesterRegionId = 7,
    String entityLabel = 'مرکز',
    String entityName = 'مرکز ۱۰۱',
    ResponseBody Function(RequestOptions o)? reply,
  }) async {
    serve(reply ?? (o) => _ok(_rolesPayload([_centerRoleRow])));
    // خواندن از کانال واقعی secure-storage می‌رود؛ پس هم ساخت درخت و هم
    // حلقهٔ انتظار داخل runAsync (الگوی بقیهٔ تست‌های شبکه‌ای همین ریپو).
    await tester.runAsync(() async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 520,
                  child: OrgRolesField(
                    centerId: centerId,
                    regionId: regionId,
                    requesterCenterId: requesterCenterId,
                    requesterRegionId: requesterRegionId,
                    entityLabel: entityLabel,
                    entityName: entityName,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 150; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (tester.any(find.text('منشی مرکز')) ||
            tester.any(find.textContaining('هنوز نقشی ندارد')) ||
            tester.any(find.textContaining('خواندن نقش‌ها ناموفق بود'))) {
          break;
        }
      }
    });
    await tester.pump();
  }

  // ============================================================
  // ۱) کانال دامنه در سرویس
  // ============================================================

  group('کانال دامنهٔ سرویس نقش', () {
    test('لیست: نشست و مقصد هر دو روی کوئری می‌نشینند', () async {
      serve((o) => _ok(_rolesPayload(const [])));
      await RoleService().getRoles(
        centerId: -1,
        regionId: 7,
        forCenterId: 101,
        forRegionId: -1,
      );
      final r = sent.single;
      expect(r.path, endsWith('/access/roles/'));
      expect(r.query['center_id'], '-1');
      expect(r.query['region_id'], '7');
      expect(r.query['for_center_id'], '101');
      expect(r.query['for_region_id'], '-1');
    });

    test('بی‌مقصد هیچ for_ای ارسال نمی‌شود (صفحهٔ مدیریت نقش‌ها)', () async {
      serve((o) => _ok(_rolesPayload(const [])));
      await RoleService().getRoles(centerId: -1, regionId: 0);
      final q = sent.single.query;
      expect(q.containsKey('for_center_id'), isFalse);
      expect(q.containsKey('for_region_id'), isFalse);
    });

    test('ایجاد: مقصد در کوئری است، نه در بدنه', () async {
      serve((o) => _ok(const {'role': _centerRoleRow}));
      await RoleService().createRole(
        {'name': 'منشی مرکز', 'code': 'SEC'},
        centerId: -1,
        regionId: 7,
        forCenterId: 101,
        forRegionId: -1,
      );
      final r = sent.single;
      expect(r.method, 'POST');
      expect(r.path, endsWith('/access/roles/create/'));
      expect(r.query['center_id'], '-1');
      expect(r.query['region_id'], '7');
      expect(r.query['for_center_id'], '101');
      expect(r.query['for_region_id'], '-1');
    });

    test('ویرایش و حذف هم همان کانال را می‌برند', () async {
      serve((o) => _ok(const {'role': _centerRoleRow}));
      await RoleService().updateRole(
        5,
        {'name': 'منشی'},
        centerId: -1,
        regionId: 7,
        forCenterId: 101,
        forRegionId: -1,
      );
      serve((o) => _ok(const {'detail': 'حذف شد'}));
      await RoleService().deleteRole(
        5,
        centerId: -1,
        regionId: 7,
        forCenterId: 101,
        forRegionId: -1,
      );
      expect(sent.map((r) => r.method), ['PUT', 'DELETE']);
      for (final r in sent) {
        expect(r.query['center_id'], '-1');
        expect(r.query['region_id'], '7');
        expect(r.query['for_center_id'], '101');
        expect(r.query['for_region_id'], '-1');
      }
    });
  });

  // ============================================================
  // ۲) بخش نقش‌ها: نمایش گیرنکردن در لود + دامنهٔ درست
  // ============================================================

  group('بخش نقش‌های سازمان', () {
    testWidgets('مرکز: مقصد = خودِ مرکز با for_center_id و نشست = کاربر', (
      tester,
    ) async {
      await pumpField(tester, centerId: 101, regionId: -1);
      final r = sent.single;
      expect(r.query['center_id'], '-1');
      expect(r.query['region_id'], '7');
      expect(r.query['for_center_id'], '101');
      expect(r.query['for_region_id'], '-1');
      expect(find.text('نقش‌های مرکز'), findsOneWidget);
      expect(find.text('منشی مرکز'), findsOneWidget);
      // دیگر اسپینر روی صحنه نیست — باگ «همیشه در حال لود» برنمی‌گردد
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('موسسه: مقصد = خودِ موسسه با for_region_id', (tester) async {
      await pumpField(
        tester,
        centerId: -1,
        regionId: 7,
        entityLabel: 'موسسه',
        entityName: 'موسسه ۷',
      );
      final r = sent.single;
      expect(r.query['for_center_id'], '-1');
      expect(r.query['for_region_id'], '7');
      expect(find.text('نقش‌های موسسه'), findsOneWidget);
    });

    testWidgets('دامنهٔ خالی → بنر «هنوز نقشی ندارد» + دکمهٔ ایجاد', (
      tester,
    ) async {
      await pumpField(tester, centerId: 101, regionId: -1, reply: (o) => _ok(_rolesPayload(const [])));
      expect(find.textContaining('هنوز نقشی ندارد'), findsOneWidget);
      expect(find.text('ایجاد نقش'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('۴۰۳ → بنر خطای فارسی با «تلاش دوباره»، بی‌گیرکردن در لود', (
      tester,
    ) async {
      await pumpField(
        tester,
        centerId: 101,
        regionId: -1,
        reply: (o) => _fail(
          403,
          'اجازهٔ مشاهدهٔ نقش‌های این دامنه را ندارید.',
        ),
      );
      expect(find.text('خواندن نقش‌ها ناموفق بود'), findsOneWidget);
      expect(
        find.text('اجازهٔ مشاهدهٔ نقش‌های این دامنه را ندارید.'),
        findsOneWidget,
      );
      expect(find.text('تلاش دوباره'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('پاسخ بی‌ساختار هم لود را معلق نمی‌کند', (tester) async {
      await pumpField(
        tester,
        centerId: 101,
        regionId: -1,
        reply: (o) => ResponseBody.fromString('<html>502</html>', 502),
      );
      expect(find.text('خواندن نقش‌ها ناموفق بود'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  // ============================================================
  // ۳–۴) دیالوگ ایجاد نقش و سیم‌کشی دو دیالوگ سازمان
  // ============================================================

  group('سیم‌کشی دیالوگ‌ها', () {
    test('فرم نقش: نشست از CenterProvider، مقصد از for_* (ایجاد و ویرایش)', () {
      final src = _flat(
        File('lib/app/pages/access_control/role_form_dialog.dart')
            .readAsStringSync(),
      );
      expect(src, contains('centerId: centerProvider.centerId'));
      expect(src, contains('regionId: centerProvider.regionId'));
      expect(src, contains('forCenterId: forCenterId'));
      expect(src, contains('forRegionId: forRegionId'));
      // مقصد از پارامتر override می‌آید، نه از Provider
      expect(src, contains('widget.centerId ?? centerProvider.centerId'));
      expect(src, contains('widget.regionId ?? centerProvider.regionId'));
    });

    test('دیالوگ مرکز: دامنهٔ نقش‌ها = خودِ مرکز، فقط در حالت ویرایش', () {
      const path = 'lib/app/pages/regions/components/_center_form_dialog.dart';
      final builder = _rolesBuilder(path);
      expect(builder, contains('OrgRolesField('));
      expect(builder, contains('centerId: widget.center.id'));
      expect(builder, contains('regionId: -1'));
      expect(builder, contains("entityLabel: 'مرکز'"));

      final src = _flat(File(path).readAsStringSync());
      expect(
        src,
        contains(
          'if (_isEdit && widget.center != null && widget.center.id > 0) ...['
          ' const SizedBox(height: 14), _buildRolesField(), ],',
        ),
      );
    });

    test('دیالوگ موسسه: دامنهٔ نقش‌ها = خودِ موسسه، فقط در حالت ویرایش', () {
      const path = 'lib/app/pages/regions/components/_region_form_dialog.dart';
      final builder = _rolesBuilder(path);
      expect(builder, contains('OrgRolesField('));
      expect(builder, contains('centerId: -1'));
      expect(builder, contains('regionId: widget.region.id'));
      expect(builder, contains("entityLabel: 'موسسه'"));

      final src = _flat(File(path).readAsStringSync());
      expect(
        src,
        contains(
          'if (_isEdit && widget.region != null && widget.region.id > 0) ...['
          ' const SizedBox(height: 14), _buildRolesField(), ],',
        ),
      );
    });
  });
}
