// test/campaign_wizard_admin_test.dart
//
// رفتار بصری ویزارد چهارگامهٔ کمپین و فرم دومرحله‌ای گردونه:
// گام‌به‌گام بودن اعتبارسنجی، بلوک شدن گام بعد، و بدنه‌ای که در گام آخر
// به سرور می‌رود (engine_config + display_config + ویترین + مرحله‌ها).

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaigns_admin_dialogs.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheels_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> captured;
  _FakeAdapter(this.captured);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (a, c) => a..addAll(c),
      );
      options.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    captured.add(options);
    return _ok(_route(options));
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'status_code': 200, 'data': data}),
  200,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

dynamic _route(RequestOptions o) {
  final p = o.path;
  if (p.contains('/stages/')) {
    // مرحله‌ها خالی‌اند تا «تکرار کمپین» موتور را خودش انتخاب کند.
    if (o.method == 'GET') return const <Map<String, dynamic>>[];
    return {
      'id': 41,
      'order': 1,
      'title': 'اولین خرید',
      'mission_type': 'FIRST_PURCHASE',
      'target_value': 1,
      'reward_kind': 'WHEEL_CHANCE',
      'reward_value': null,
    };
  }
  if (p.contains('wheels/')) return {'id': 3, 'title': 'گردونه'};
  if (o.method == 'GET' && p.endsWith('campaigns/admin/')) {
    // کمپین والد، برای دراپ‌داون «کمپین والد» فرم گردونه
    return const [
      {'id': 5, 'code': 'AUTUMN', 'title': 'جشن پاییز'},
    ];
  }
  return {'id': 7, 'code': 'C-7', 'title': 'کمپین'};
}

Map<String, dynamic> _body(RequestOptions o) {
  final raw = o.extra['body'] ?? o.data;
  if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const {};
}

Future<void> _open(
  WidgetTester tester,
  void Function(BuildContext) op,
) async {
  await tester.pumpWidget(
    // NoSplash: در این محیط تست، اسپلشِ Material 3 به شیدر
    // `shaders/ink_sparkle.frag` نیاز دارد که موجود نیست.
    MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => op(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// فیلدی که برچسبش بالای خودِ آن است (ساختار KitTextField).
Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is KitTextField && w.label == label),
  matching: find.byType(TextField),
);

Future<void> _type(WidgetTester tester, String label, String text) async {
  final field = _field(label);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// کمپینی با بازهٔ زمانی پرشده تا گام ۱ بدون تقویم رد شود.
CampaignModel _prefilled() => CampaignModel(
  id: 7,
  code: 'AUTUMN',
  title: 'جشن پاییز',
  startsAt: DateTime(2026, 9, 1),
  endsAt: DateTime(2026, 10, 1),
);

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized());

  void surface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  late List<RequestOptions> captured;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured = <RequestOptions>[];
    ApiClient().dio.httpClientAdapter = _FakeAdapter(captured);
  });

  /// روی آخرین تطبیق کلیک می‌کند و اگر داخل فهرستِ اسکرول‌شونده بود،
  /// پیش از کلیک آن را قابل‌مشاهده می‌کند.
  Future<void> tapText(WidgetTester tester, String label) async {
    final target = find.text(label).last;
    if (find.ancestor(of: target, matching: find.byType(Scrollable))
        .evaluate()
        .isNotEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> tapStep(WidgetTester tester, String label) async {
    await tapText(tester, label);
  }

  Future<void> chooseEngine(WidgetTester tester, String label) async {
    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pumpAndSettle();
    await tapText(tester, label);
  }

  Future<void> tapColor(WidgetTester tester, String name) async {
    await tester.ensureVisible(find.byTooltip(name));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(name));
    await tester.pumpAndSettle();
  }

  group('ویزارد کمپین', () {
    testWidgets('چهار گام را به ترتیب نشان می‌دهد', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) => showCampaignFormDialog(c, existing: _prefilled(), duplicate: true)
            .ignore(),
      );
      expect(find.text('مشخصات'), findsWidgets);
      expect(find.text('مکانیزم پاداش'), findsWidgets);
      expect(find.text('ویترین'), findsWidgets);
      expect(find.text('ظاهر و بنر'), findsWidgets);

      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'گام بعد');
      expect(find.text('نمایش در فهرست کمپین‌ها'), findsOneWidget);
      expect(find.text('ترتیب نمایش (بزرگ‌تر = بالاتر)'), findsOneWidget);
      await tapStep(tester, 'گام بعد');
      expect(find.text('رنگ اصلی'), findsOneWidget);
      expect(find.text('عنوان قهرمان'), findsOneWidget);
      expect(find.text('تصویر بنر'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('گام اول بدون تاریخ باز نمی‌شود', (tester) async {
      surface(tester);
      await _open(tester, (c) => showCampaignFormDialog(c).ignore());
      await tapStep(tester, 'گام بعد');
      expect(find.text('کد و عنوان الزامی است'), findsOneWidget);
      // همان گام باقی می‌ماند
      expect(find.text('کد کمپین'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('گام دوم با موتور ناقص ذخیره نمی‌کند', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) =>
            showCampaignFormDialog(c, existing: _prefilled(), duplicate: true)
                .ignore(),
      );
      await tapStep(tester, 'گام بعد');
      await chooseEngine(tester, 'به ازای هر N تومان خرید');
      await tapStep(tester, 'گام بعد');
      expect(
        find.text('پیکربندی موتور یا مرحله‌های چالش کامل نیست'),
        findsOneWidget,
      );
      expect(find.text('نمایش در فهرست کمپین‌ها'), findsNothing);
      expect(captured.where((o) => o.method == 'POST'), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('گام آخر کمپین را با ظاهر و ویترین می‌فرستد', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) =>
            showCampaignFormDialog(c, existing: _prefilled(), duplicate: true)
                .ignore(),
      );
      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'گام بعد');

      await _type(tester, 'عنوان قهرمان', 'پاییزِ جایزه');
      await tapColor(tester, 'یاسی');

      await tapStep(tester, 'ایجاد کمپین');

      final create = captured.firstWhere(
        (o) => o.method == 'POST' && o.path == 'api/v1/campaigns/admin/',
      );
      final body = _body(create);
      expect(body['code'], 'AUTUMN_COPY');
      expect(body['title'], 'جشن پاییز');
      expect(body['show_in_list'], isTrue);
      expect(body['is_featured'], isFalse);
      expect(body['engine_config'], isEmpty);
      final display = Map<String, dynamic>.from(
        body['display_config'] as Map,
      );
      expect(display['color'], '#5B8DEF');
      expect(
        CampaignDisplayConfig.fromConfig(display).heroHeading,
        'پاییزِ جایزه',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('خاموش‌کردن نمایش در لیست، «ویژه» را هم می‌بندد', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) =>
            showCampaignFormDialog(c, existing: _prefilled(), duplicate: true)
                .ignore(),
      );
      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'گام بعد');

      // سوییچ ۰ = نمایش در فهرست، سوییچ ۱ = ویژه
      await tester.tap(find.byType(KitToggle).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(KitToggle).first);
      await tester.pumpAndSettle();

      final tile = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('ویژه (بنر صفحه)'),
              matching: find.byType(Opacity),
            )
            .last,
      );
      expect(tile.opacity, 0.45);

      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'ایجاد کمپین');

      final body = _body(
        captured.firstWhere(
          (o) => o.method == 'POST' && o.path == 'api/v1/campaigns/admin/',
        ),
      );
      expect(body['show_in_list'], isFalse);
      expect(body['is_featured'], isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('چالش مأموریتی مرحله‌ها را جدا ذخیره می‌کند', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) =>
            showCampaignFormDialog(c, existing: _prefilled(), duplicate: true)
                .ignore(),
      );
      await tapStep(tester, 'گام بعد');
      await chooseEngine(tester, 'چالش مأموریتی — مرحله‌به‌مرحله');

      await tapStep(tester, 'افزودن مرحله');
      expect(find.text('مرحله ۱'), findsOneWidget);
      // عنوان خالی → گام بعد رد می‌شود
      await tapStep(tester, 'گام بعد');
      expect(
        find.text('پیکربندی موتور یا مرحله‌های چالش کامل نیست'),
        findsOneWidget,
      );

      await _type(tester, 'عنوان مرحله', 'اولین خرید');
      // تکلیف پیش‌فرض (ANY_PURCHASE) هدف می‌خواهد؛ تکلیف تک‌بار هدف را ۱ می‌کند
      expect(_field('هدف'), findsOneWidget);
      // ترتیب دراپ‌داون‌های گام ۲: موتور، تکلیف، جایزهٔ مرحله
      await tester.tap(find.byType(DropdownButton<int>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تکمیل اطلاعات پروفایل').last);
      await tester.pumpAndSettle();
      expect(find.text('این تکلیف تک‌بار است؛ هدف همیشه ۱.'), findsOneWidget);
      expect(_field('هدف'), findsNothing);

      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'گام بعد');
      await tapStep(tester, 'ایجاد کمپین');

      final paths = captured.map((o) => '${o.method} ${o.path}').toList();
      expect(paths, contains('POST api/v1/campaigns/admin/'));
      expect(paths, contains('POST api/v1/campaigns/admin/7/stages/'));
      final stage = _body(
        captured.firstWhere(
          (o) => o.method == 'POST' && o.path.endsWith('/stages/'),
        ),
      );
      expect(stage['title'], 'اولین خرید');
      expect(stage['order'], 1);
      expect(stage['mission_type'], 'PROFILE_COMPLETE');
      expect(stage['target_value'], 1);
      expect(stage['reward_kind'], 'WHEEL_CHANCE');
      expect(stage['reward_value'], isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('فرم گردونه', () {
    testWidgets('ایجاد گردونه بدون عنوان و بازهٔ زمانی باز نمی‌شود',
        (tester) async {
      surface(tester);
      await _open(tester, (c) => showWheelCreateDialog(c).ignore());
      expect(find.text('مشخصات'), findsWidgets);
      expect(find.text('ویترین و ظاهر'), findsWidgets);
      expect(find.text('چرخش/کاربر'), findsOneWidget);
      expect(find.text('چرخش/روز'), findsOneWidget);

      await tapStep(tester, 'گام بعد');
      expect(find.text('عنوان و بازهٔ زمانی الزامی است'), findsOneWidget);
      expect(find.text('نمایش در فهرست کمپین‌ها'), findsNothing);
      expect(captured.where((o) => o.method != 'GET'), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ویرایش گردونه مقدارهای ذخیره‌شده را پیش‌پر و می‌فرستد',
        (tester) async {
      surface(tester);
      final wheel = WheelModel.fromJson(const {
        'id': 3,
        'campaign': 5,
        'title': 'گردونهٔ هفته',
        'starts_at': '2026-09-01T00:00:00Z',
        'ends_at': '2026-10-01T00:00:00Z',
        'max_spin_per_customer': 4,
        'max_spin_per_day': 2,
        'display_config': {
          'color': '#F06292',
          'hero_heading': 'گردونهٔ هفته',
        },
        'show_in_list': true,
        'is_featured': true,
        'showcase_order': 6,
      });
      await _open(tester, (c) => showWheelEditDialog(c, wheel).ignore());
      expect(find.text('4'), findsWidgets);
      expect(find.text('2'), findsWidgets);

      await tapStep(tester, 'گام بعد');
      // گردونه مستقل هم تمام ویژگی‌های ظاهری کمپین را دارد
      expect(find.text('نمایش در فهرست کمپین‌ها'), findsOneWidget);
      expect(find.text('رنگ اصلی'), findsOneWidget);
      expect(find.text('عنوان قهرمان'), findsOneWidget);
      expect(find.text('تصویر بنر'), findsOneWidget);
      expect(
        find.text('فیلد خالی = همان مقدار کمپین مادر؛ مقدار گردونه مقدم است.'),
        findsOneWidget,
      );

      await tapStep(tester, 'ذخیره');

      final saved = captured.firstWhere(
        (o) => o.method == 'PATCH' && o.path == 'api/v1/wheels/admin/3/',
      );
      final body = _body(saved);
      expect(body['title'], 'گردونهٔ هفته');
      expect(body['campaign'], 5);
      expect(body['max_spin_per_customer'], 4);
      expect(body['show_in_list'], isTrue);
      expect(body['is_featured'], isTrue);
      expect(body['showcase_order'], 6);
      final display = Map<String, dynamic>.from(
        body['display_config'] as Map,
      );
      expect(display['color'], '#F06292');
      expect(
        CampaignDisplayConfig.fromConfig(display).heroHeading,
        'گردونهٔ هفته',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
