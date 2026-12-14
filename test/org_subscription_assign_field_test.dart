// test/org_subscription_assign_field_test.dart
/*
 * انتخابگر «اشتراک سازمان» + «منوهای مجاز» در فرم مرکز و منطقه.
 *
 * چهار چیزی که این تست قفل می‌کند:
 * ۱) فهرست فقط پلن‌های همین مخاطب است و افزودنی‌ها داخلش نمی‌آیند.
 * ۲) اعطا با id همان سازمان (از پاسخ سرور یا رکورد ویرایش) و همان
 *    audience_type به admin/grant/ می‌رود؛ بدون انتخاب هیچ درخواستی نمی‌رود.
 * ۳) ردیف برای دامنه‌ای جز «مدیریت کل» اصلاً ساخته نمی‌شود — در دو دیالوگ.
 * ۴) منوهای مجاز سه حالت‌اند (ثبت‌نشده / صریحاً هیچ / فهرست) و فهرستِ
 *    انتخاب‌شده یا با پلن تازه به admin/grant/ می‌رود، یا بی‌پلن به
 *    admin/scope/menus/.
 */

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/regions/pages/components/_subscription_assign_field.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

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

class _Recorded {
  _Recorded(this.method, this.path, this.body);
  final String method;
  final String path;
  final Map<String, dynamic> body;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler, this.sink);

  final ResponseBody Function(RequestOptions options) handler;
  final List<_Recorded> sink;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    var raw = options.data;
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      raw = utf8.decode(bytes, allowMalformed: true);
    }
    sink.add(
      _Recorded(
        options.method,
        options.path,
        raw is String
            ? (jsonDecode(raw) as Map).cast<String, dynamic>()
            : <String, dynamic>{if (raw is Map) ...raw.cast<String, dynamic>()},
      ),
    );
    return handler(options);
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'status_code': 200, 'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ResponseBody _err(String code, String msg, int status) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': false,
        'status_code': status,
        'message': msg,
        'errors': {'code': code},
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

/// همان پلن‌هایی که سرور در admin/plans/ می‌گذارد — دو مخاطب + یک افزودنی.
const _plans = [
  {'id': 11, 'code': 'C-A', 'title': 'پلن مرکز یک', 'audience_type': 'CENTER'},
  {'id': 12, 'code': 'C-B', 'title': 'پلن مرکز دو', 'audience_type': 'CENTER'},
  {'id': 21, 'code': 'R-A', 'title': 'پلن موسسه', 'audience_type': 'REGION'},
  {'id': 31, 'code': 'U-A', 'title': 'پلن متقاضی', 'audience_type': 'CUSTOMER'},
  {
    'id': 41,
    'code': 'A-A',
    'title': 'افزودنی فضا',
    'audience_type': 'CENTER',
    'plan_type': 'ADDON',
  },
];

class _Org {
  const _Org(this.id);
  final dynamic id;
}

/// منبع دیالوگ با فاصله‌های خط‌چین حذف‌شده — گاردها به indent وابسته نمانند.
String _flat(String source) => source.replaceAll(RegExp(r'\s+'), ' ');

/// هر دیالوگ سازمان، مخاطب خودش را به سرور می‌فرستد.
const _dialogAudiences = <String, String>{
  'lib/app/pages/regions/components/_region_form_dialog.dart': 'REGION',
  'lib/app/pages/regions/components/_center_form_dialog.dart': 'CENTER',
};

/// رجیستری منوها — سرور آن را به همان ترتیب درختی می‌دهد.
const _menuRows = [
  {'id': 1, 'title': 'مالی', 'label': 'مالی'},
  {'id': 2, 'title': 'wallet', 'label': 'مالی > کیف‌پول'},
  {'id': 3, 'title': 'tx', 'label': 'مالی > کیف‌پول > تعاملات'},
  {'id': 4, 'title': 'reports', 'label': 'گزارش‌ها'},
];

/// پاسخ خواندنِ مجازهای منو؛ `declared == null` یعنی «ثبت‌نشده».
Map<String, dynamic> scopeReply(List<int>? declared) => {
  'audience_type': 'CENTER',
  'owner_id': 7,
  'declared': declared,
  'effective': declared,
  'subscriptions': declared == null ? const <int>[] : const <int>[91],
};

void main() {
  late List<_Recorded> sent;

  setUpAll(_loadVazirmatn);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    sent = <_Recorded>[];
  });

  void serve({
    List<dynamic> plans = const [],
    List<dynamic> menuRows = const [],
    Map<String, dynamic>? scope,
    ResponseBody Function()? failure,
  }) {
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) {
      if (failure != null) return failure();
      final path = o.path;
      if (path.endsWith('scope/menus/')) {
        return _ok(scope ?? scopeReply(null));
      }
      if (path.endsWith('parent-choices/')) return _ok(menuRows);
      if (o.method == 'GET') return _ok(plans);
      return _ok(const {'id': 501, 'plan': 11, 'status': 'ACTIVE'});
    }, sent);
  }

  Future<OrgGrantController> pumped(
    WidgetTester tester, {
    String audience = 'CENTER',
    List<dynamic> plans = const [],
    List<dynamic> menuRows = const [],
    Object? owner,
    Map<String, dynamic>? scope,
    CenterProvider? center,
    ResponseBody Function()? failure,
  }) async {
    serve(plans: plans, menuRows: menuRows, scope: scope, failure: failure);
    final controller = OrgGrantController();
    // خواندن باید *آغاز*ش داخل runAsync باشد؛ وگرنه کانال secure-storage
    // در زون fake-async هیچ‌وقت جواب نمی‌آید. هر دو خواندن کشِ یک‌بارمصرف
    // دارند (بر اساس مخاطب و id مالک)، پس postFrameCallback خود ویجت
    // درخواست دوم را نمی‌فرستد.
    await tester.runAsync(() async {
      await controller.load(audience);
      await controller.loadMenus(audience, owner);
    });
    // دامنهٔ نشست از provider خوانده می‌شود؛ بی‌آن هیچ `center_id`/`region_id`
    // روی درخواست نمی‌نشیند (تست‌های بدنه روی همین قفل‌اند).
    Widget field = SubscriptionAssignField(
      audienceType: audience,
      controller: controller,
      owner: owner,
    );
    if (center != null) {
      field = ChangeNotifierProvider<CenterProvider>.value(
        value: center,
        child: field,
      );
    }
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: SizedBox(
              width: 520,
              child: SingleChildScrollView(child: field),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return controller;
  }

  /// رجیستری منوها را از شبکه می‌خواند تا tapped‌شدنِ کادر فقط دیالوگ باز کند.
  Future<void> warmMenus(WidgetTester tester, OrgGrantController c) =>
      tester.runAsync(() => c.menuOptions());

  group('فهرست پلن‌های انتخابگر', () {
    testWidgets('فقط پلنِ همین مخاطب می‌آید؛ افزودنی و متقاضی نه', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans);
      expect(controller.plans.map((p) => p.title).toList(), [
        'پلن مرکز یک',
        'پلن مرکز دو',
      ]);
      // آیتم‌ها فقط وقتی منو باز شود روی صحنه‌اند
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text('پلن مرکز یک'), findsOneWidget);
      expect(find.text('پلن موسسه'), findsNothing);
      expect(find.text('پلن متقاضی'), findsNothing);
      expect(find.text('افزودنی فضا'), findsNothing);
    });

    testWidgets('برای موسسه همان ردیف REGION فهرست می‌شود', (tester) async {
      final controller = await pumped(
        tester,
        audience: 'REGION',
        plans: _plans,
      );
      expect(controller.plans.map((p) => p.title).toList(), ['پلن موسسه']);
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text('پلن موسسه'), findsOneWidget);
      expect(find.text('پلن مرکز یک'), findsNothing);
    });

    testWidgets('خطای خواندن فهرست در جای خود نوشته می‌شود', (tester) async {
      await pumped(
        tester,
        failure: () => _err('NETWORK', 'دسترسی ممکن نیست', 403),
      );
      expect(find.text('دسترسی ممکن نیست'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    });
  });

  group('اعطا', () {
    testWidgets('انتخابِ واقعی، بدنهٔ درست را به admin/grant/ می‌فرستد', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans);
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('پلن مرکز دو').last);
      await tester.pumpAndSettle();
      expect(controller.planId, 12);

      final error = await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      expect(error, isNull);
      final grant = sent.last;
      expect(grant.method, 'POST');
      expect(grant.path.endsWith('admin/grant/'), isTrue);
      expect(grant.body, {
        'audience_type': 'CENTER',
        'owner_id': 7,
        'plan_id': 12,
      });
    });

    testWidgets('id رشته‌ای پاسخ سرور (ایجاد) هم خوانده می‌شود', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans);
      controller.select(11);
      await tester.pump();
      await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org('9')),
      );
      expect(sent.last.path.endsWith('admin/grant/'), isTrue);
      expect(sent.last.body['owner_id'], 9);
    });

    testWidgets('بدون انتخاب هیچ درخواستی به سرور نمی‌رود', (tester) async {
      final controller = await pumped(tester, plans: _plans);
      expect(controller.hasChanges, isFalse);
      final error = await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      expect(error, isNull);
      expect(sent.where((r) => r.path.endsWith('admin/grant/')), isEmpty);
    });

    testWidgets('رد شدنِ سرور با پیام فارسی خودش به دیالوگ برمی‌گردد', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans);
      controller.select(11);
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) => _err('REGION_VETO', 'این پلن قابل اعطا نیست', 409),
        sent,
      );
      final error = await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      expect(error, 'این پلن قابل اعطا نیست');
      expect(describeError(CommerceApiException(code: 'X', message: 'ی')), 'ی');
    });
  });

  group('منوهای مجاز', () {
    test('سه حالتِ سرور سه جور نوشته می‌شود', () {
      final c = OrgGrantController();
      expect(c.menusSummary, 'همهٔ منوها (محدود نشده)');
      expect(c.menusRestricted, isFalse);
      expect(c.hasChanges, isFalse);

      c.pickMenus([3, 1, 1]);
      expect(c.menuIds, [1, 3]);
      expect(c.menusSummary, '۲ منوی مجاز');
      expect(c.menusRestricted, isTrue);
      expect(c.hasChanges, isTrue);

      c.pickMenus(<int>[]);
      expect(c.menusSummary, 'هیچ منویی مجاز نیست');
    });

    testWidgets('ثبت‌نشده با «صریحاً هیچ» یکی نشان داده نمی‌شود', (
      tester,
    ) async {
      await pumped(tester, plans: _plans, owner: _Org(7));
      expect(find.text('همهٔ منوها (محدود نشده)'), findsOneWidget);

      await pumped(
        tester,
        plans: _plans,
        owner: _Org(7),
        scope: scopeReply(const <int>[]),
      );
      expect(find.text('هیچ منویی مجاز نیست'), findsOneWidget);
      expect(find.text('همهٔ منوها (محدود نشده)'), findsNothing);
    });

    testWidgets('در «ایجاد» چیزی برای خواندن نیست؛ درخواست نمی‌رود', (
      tester,
    ) async {
      await pumped(tester, plans: _plans);
      expect(
        sent.where((r) => r.path.endsWith('scope/menus/')),
        isEmpty,
        reason: 'تا سازمان id نگیرد اشتراکی نیست که فهرستی داشته باشد',
      );
    });

    testWidgets('انتخاب از دیالوگ، خلاصه و دامنهٔ درخواست را عوض می‌کند', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = await pumped(
        tester,
        plans: _plans,
        menuRows: _menuRows,
        owner: _Org(7),
      );
      await warmMenus(tester, controller);

      await tester.tap(find.text('همهٔ منوها (محدود نشده)'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsNWidgets(4));
      // ترتیب سرور نگه داشته می‌شود: والد پیش از فرزند
      expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .map((e) => (e.title as Text).data)
            .toList(),
        ['مالی', 'مالی > کیف‌پول', 'مالی > کیف‌پول > تعاملات', 'گزارش‌ها'],
      );

      await tester.tap(find.widgetWithText(CheckboxListTile, 'مالی > کیف‌پول'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ثبت فهرست'));
      await tester.pumpAndSettle();

      expect(controller.menuIds, [2]);
      expect(find.text('۱ منوی مجاز'), findsOneWidget);
    });

    testWidgets('فهرست با پلن تازه هم‌زمان به admin/grant/ می‌رود', (
      tester,
    ) async {
      final controller = await pumped(
        tester,
        plans: _plans,
        owner: _Org(7),
        scope: scopeReply(const [9]),
      );
      controller.select(12);
      controller.pickMenus([1, 3]);

      final error = await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      expect(error, isNull);
      final grant = sent.last;
      expect(grant.path.endsWith('admin/grant/'), isTrue);
      expect(grant.body, {
        'audience_type': 'CENTER',
        'owner_id': 7,
        'plan_id': 12,
        // جایگزینی کامل، نه الحاق: فهرستِ ارسالی همان چیزی است که ادمین دید
        'menu_ids': [1, 3],
      });
    });

    testWidgets('فقط فهرست منو، بی‌پلن به admin/scope/menus/ می‌رود', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans, owner: _Org(7));
      controller.pickMenus([2]);

      final error = await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      expect(error, isNull);
      expect(
        sent.where((r) => r.path.endsWith('admin/grant/')),
        isEmpty,
        reason: 'پلن تازه‌ای انتخاب نشده، پس اشتراک تازه هم ساخته نمی‌شود',
      );
      final write = sent.last;
      expect(write.method, 'POST');
      expect(write.path.endsWith('scope/menus/'), isTrue);
      expect(write.body, {
        'audience_type': 'CENTER',
        'owner_id': 7,
        'menu_ids': [2],
      });
    });

    testWidgets('خطای رجیستری دیالوگ را باز نمی‌کند و در کادر نوشته می‌شود', (
      tester,
    ) async {
      final controller = await pumped(tester, plans: _plans);
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) => _err('MENUS_UNAVAILABLE', 'رجیستری منوها نیامد', 500),
        sent,
      );
      final options = await tester.runAsync(() => controller.menuOptions());
      expect(options, isNull);
      await tester.pump();
      expect(find.text('خطا در ارتباط با سرور'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
    });
    testWidgets('دامنهٔ نشست روی هر دو درخواست ادمین می‌نشیند', (tester) async {
      // CenterAccessPermission بی‌center_id/region_id پاسخ را ۴۰۳ می‌کند.
      final scope = CenterProvider()..setCenter(centerId: 5, regionId: 2);
      final controller = await pumped(
        tester,
        plans: _plans,
        owner: _Org(7),
        center: scope,
      );
      expect(controller.menuIds, isEmpty);

      controller.pickMenus([4]);
      await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      final write = sent.last;
      expect(write.path.endsWith('scope/menus/'), isTrue);
      expect(write.body['center_id'], 5);
      expect(write.body['region_id'], 2);

      controller.select(11);
      await tester.runAsync(
        () => controller.grant(audienceType: 'CENTER', owner: _Org(7)),
      );
      final grant = sent.last;
      expect(grant.path.endsWith('admin/grant/'), isTrue);
      expect(grant.body['center_id'], 5);
      expect(grant.body['menu_ids'], [4]);
    });
  });

  group('قاعدهٔ دامنه در دو دیالوگ', () {
    for (final entry in _dialogAudiences.entries) {
      test(
        '${entry.key}: انتخابگر پشت isGlobalScope و اعطا پس از ذخیرهٔ موفق',
        () {
          final source = File(entry.key).readAsStringSync();
          final flat = _flat(source);

          final guard = flat.indexOf('isGlobalScope) ...[');
          expect(
            guard,
            greaterThan(0),
            reason: 'ردیف باید پشت گارد دامنه باشد',
          );
          final field = flat.indexOf('SubscriptionAssignField(', guard);
          expect(field, greaterThan(guard));
          expect(
            field - guard,
            lessThan(120),
            reason: 'ردیف باید همان داخل گارد باشد',
          );
          expect(
            flat,
            contains("SubscriptionAssignField( audienceType: '${entry.value}'"),
          );

          expect(
            flat,
            contains(
              "if (_grantController.hasChanges && centerProvider.isGlobalScope) {",
            ),
            reason: 'اعطا باید همین شرط دامنه را داشته باشد',
          );
          // اعطا بعد از موفقیت ذخیرهٔ سازمان و با مالک همان رکورد
          final success = flat.indexOf("if (result['success']) {");
          final grant = flat.indexOf('_grantController.grant(');
          expect(success, greaterThan(0));
          expect(
            grant,
            greaterThan(success),
            reason: 'تا سازمان ذخیره نشده، اشتراکی اعطا نمی‌شود',
          );
          expect(
            flat.substring(grant, grant + 200),
            contains('owner:'),
            reason: 'مالک باید همان رکورد سازمان باشد',
          );

          // کادر منوها هم همان رکورد را می‌گیرد تا فهرست ثبت‌شده خوانده شود
          expect(
            flat.substring(field, field + 220),
            contains('owner:'),
            reason: 'در ویرایش، id سازمان باید به انتخابگر برسد',
          );
        },
      );
    }
  });
}
