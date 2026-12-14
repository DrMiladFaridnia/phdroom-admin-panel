// test/campaign_budget_hold_admin_test.dart
//
// نقاط کنترل «بلوک بودجه» در ادمین: کمپین ریالی بدون صاحب کیف‌پول ذخیره
// نمی‌شود، کارت بودجه پیش از ذخیره مبلغ بلوک و کسری را می‌گوید، و خطای
// ۴۰۹ِ بلوک (WALLET_HOLD_FAILED) با متن کسری به گام اول برمی‌گردد.
// ریسک قطعه‌های ریالی گردونه هم از همان `exposure` سرور خوانده می‌شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaigns_admin_dialogs.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheels_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

const _centerId = 12;
const _budget = 5000000;
const _available = 3000000;

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({required this.holdFailed});

  final List<RequestOptions> captured = [];
  final bool holdFailed;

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
    final p = options.path;
    if (p.contains('wallet/admin/scope')) {
      return _ok(options.queryParameters['mode'] == 'center'
          ? {
              'mode': 'center',
              'wallet': {
                'balance': _available + 7000000,
                'blocked_amount': 7000000,
                'available_balance': _available,
              },
            }
          : {
              'mode': 'me',
              'targets': const [
                {'kind': 'me', 'id': null, 'label': 'کیف‌پول من'},
                {
                  'kind': 'center',
                  'id': _centerId,
                  'label': 'مرکز آریا',
                  'can_adjust': true,
                },
              ],
            });
    }
    if (p.contains('/stages/')) {
      return _ok(const <Map<String, dynamic>>[]);
    }
    if (options.method == 'GET' && p.endsWith('campaigns/admin/')) {
      return _ok(const [
        {'id': 5, 'code': 'AUTUMN', 'title': 'جشن پاییز'},
      ]);
    }
    if (options.method == 'POST' && holdFailed) {
      return _err(
        409,
        'WALLET_HOLD_FAILED',
        'موجودی کیف‌پول مرکز برای بلوک بودجه کافی نیست',
        {'requested': _budget, 'available': _available},
      );
    }
    return _ok(const {'id': 7, 'code': 'C-7', 'title': 'کمپین'});
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'status_code': 200, 'data': data}),
  200,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

ResponseBody _err(
  int status,
  String code,
  String message,
  Map<String, dynamic> details,
) => ResponseBody.fromString(
  jsonEncode({
    'success': false,
    'status_code': status,
    'message': message,
    'data': null,
    'errors': {'code': code, ...details},
  }),
  status,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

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

/// عنصر زیرِ تاِ دیالوگ را با اسکرول بیرون می‌آورد تا کلیک بخورد.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200,
      scrollable: find.byType(Scrollable).last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

Future<void> _tapText(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

CampaignModel _campaign({BudgetBlockModel budget = BudgetBlockModel.empty}) =>
    CampaignModel(
      id: 7,
      code: 'AUTUMN',
      title: 'جشن پاییز',
      budgetLimit: _budget,
      startsAt: DateTime(2026, 9, 1),
      endsAt: DateTime(2026, 10, 1),
      center: budget.ownerId,
      budget: budget,
    );

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
  });

  void surface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> mount(WidgetTester tester, {required bool holdFailed}) async {
    ApiClient().dio.httpClientAdapter = _FakeAdapter(holdFailed: holdFailed);
  }

  group('بلوک بودجه در ویزارد کمپین', () {
    testWidgets('بودجهٔ ریالی بدون صاحب کیف‌پول از گام اول رد نمی‌شود', (
      tester,
    ) async {
      surface(tester);
      final fake = _FakeAdapter(holdFailed: false);
      ApiClient().dio.httpClientAdapter = fake;
      await _open(
        tester,
        (c) => showCampaignFormDialog(
          c,
          existing: _campaign(),
          duplicate: true,
        ).ignore(),
      );
      await _tapText(tester, 'گام بعد');
      expect(
        find.text('برای بودجهٔ ریالی، مرکز یا موسسهٔ تأمین مالی را انتخاب کنید'),
        findsOneWidget,
      );
      expect(
        fake.captured.where((o) => o.method != 'GET'),
        isEmpty,
        reason: 'بدون صاحب پول هیچ درخواستی به سرور نمی‌رود',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('با انتخاب مرکز، کارت مبلغ بلوک و کسری را پیش از ذخیره می‌گوید',
        (tester) async {
      surface(tester);
      final fake = _FakeAdapter(holdFailed: false);
      ApiClient().dio.httpClientAdapter = fake;
      await _open(
        tester,
        (c) => showCampaignFormDialog(
          c,
          existing: _campaign(),
          duplicate: true,
        ).ignore(),
      );
      // صاحب پول: تنها DropdownButton<String> گام اول همان فیلد دامنه است.
      final dropdown = find.byType(DropdownButton<String>).first;
      await _reveal(tester, dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await _tapText(tester, 'مرکز · مرکز آریا');

      final card = find.text('صاحب پول');
      await _reveal(tester, card);
      expect(card, findsOneWidget);
      expect(
        find.text(CommerceFormat.money(_budget)),
        findsWidgets,
        reason: 'مورد نیاز = سقف بودجهٔ تایپ‌شده',
      );
      expect(
        find.text(CommerceFormat.money(_available)),
        findsOneWidget,
        reason: 'موجودی قابل استفادهٔ دامنه از سرویس کیف‌پول',
      );
      expect(find.textContaining('بلوک می‌شود'), findsOneWidget);
      expect(find.textContaining('کسری'), findsOneWidget);

      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'ایجاد کمپین');

      final create = fake.captured.firstWhere(
        (o) => o.method == 'POST' && o.path == 'api/v1/campaigns/admin/',
      );
      final body = _body(create);
      expect(body['budget_limit'], _budget);
      expect(body['center'], _centerId);
      expect(body['region'], isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('خطای بلوک سرور، متن کسری را نشان می‌دهد و به گام اول برمی‌گردد',
        (tester) async {
      surface(tester);
      final fake = _FakeAdapter(holdFailed: true);
      ApiClient().dio.httpClientAdapter = fake;
      await _open(
        tester,
        (c) => showCampaignFormDialog(
          c,
          existing: _campaign(),
          duplicate: true,
        ).ignore(),
      );
      final dropdown = find.byType(DropdownButton<String>).first;
      await _reveal(tester, dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await _tapText(tester, 'مرکز · مرکز آریا');

      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'ایجاد کمپین');

      expect(
        find.textContaining('موجودی کیف‌پول مرکز برای بلوک بودجه کافی نیست'),
        findsOneWidget,
      );
      expect(find.textContaining('لازم · قابل استفاده'), findsOneWidget);
      // بازگشت به گام اول تا صاحب پول/بودجه اصلاح شود
      expect(find.text('کد کمپین'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('وضعیت ذخیره‌شدهٔ سرور در کارت دیده می‌شود', (tester) async {
      surface(tester);
      await mount(tester, holdFailed: false);
      final budget = const BudgetBlockModel(
        owed: _budget,
        held: _budget,
        gap: 0,
        ownerType: 'center',
        ownerId: _centerId,
        ownerName: 'مرکز آریا',
        ownerBalance: _budget + _available,
        ownerAvailable: _available,
      );
      await _open(
        tester,
        (c) => showCampaignDetailsDialog(c, _campaign(budget: budget)).ignore(),
      );
      expect(find.text('بلوک بودجه'), findsOneWidget);
      expect(find.text('مرکز · مرکز آریا'), findsOneWidget);
      expect(find.text('پوشش کامل است؛ بلوک تازه‌ای لازم نیست.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('گردونه', () {
    testWidgets('دامنهٔ تأمین مالی ذخیره‌شده پیش‌پر و دوباره فرستاده می‌شود', (
      tester,
    ) async {
      surface(tester);
      final fake = _FakeAdapter(holdFailed: false);
      ApiClient().dio.httpClientAdapter = fake;
      final wheel = WheelModel.fromJson(const {
        'id': 3,
        'campaign': 5,
        'center': 12,
        'title': 'گردونهٔ هفته',
        'starts_at': '2026-09-01T00:00:00Z',
        'ends_at': '2026-10-01T00:00:00Z',
        'budget': {
          'budget_required': '4000000',
          'budget_held': '4000000',
          'budget_gap': '0',
          'funding_owner_type': 'center',
          'funding_owner_id': 12,
          'funding_owner_name': 'مرکز آریا',
          'owner_available_balance': '9000000',
        },
        'segments': [
          {
            'id': 1,
            'title': 'جایزهٔ نقدی',
            'reward_type': 'WALLET_CREDIT',
            'reward_value': '500000',
            'max_wins': 10,
            'current_wins': 2,
            'is_active': true,
            'exposure': '4000000',
          },
        ],
      });
      await _open(tester, (c) => showWheelEditDialog(c, wheel).ignore());

      final cardTitle = find.text('بلوک بودجهٔ جوایز ریالی');
      await _reveal(tester, cardTitle);
      expect(cardTitle, findsOneWidget);
      expect(find.text('مرکز · مرکز آریا'), findsWidgets);
      expect(find.text(CommerceFormat.money(4000000)), findsWidgets);

      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'ذخیره');

      final saved = fake.captured.firstWhere(
        (o) => o.method == 'PATCH' && o.path == 'api/v1/wheels/admin/3/',
      );
      expect(_body(saved)['center'], _centerId);
      expect(tester.takeException(), isNull);
    });

    testWidgets('کمپین والدِ خارج از فهرست، فرم را نمی‌شکند و حفظ می‌شود', (
      tester,
    ) async {
      surface(tester);
      final fake = _FakeAdapter(holdFailed: false);
      ApiClient().dio.httpClientAdapter = fake;
      // فهرست سرور فقط id 5 را برمی‌گرداند؛ والد این گردونه ۹۹ است.
      final wheel = WheelModel.fromJson(const {
        'id': 9,
        'campaign': 99,
        'title': 'گردونهٔ کمپین بایگانی',
        'starts_at': '2026-09-01T00:00:00Z',
        'ends_at': '2026-10-01T00:00:00Z',
      });
      await _open(tester, (c) => showWheelEditDialog(c, wheel).ignore());

      expect(find.textContaining('خارج از فهرست فعال'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'ذخیره');

      final saved = fake.captured.firstWhere(
        (o) => o.method == 'PATCH' && o.path == 'api/v1/wheels/admin/9/',
      );
      expect(_body(saved)['campaign'], 99);
      expect(tester.takeException(), isNull);
    });
  });

  group('مدل', () {
    test('ریسک قطعه و بلوک بودجه از پاسخ سرور خوانده می‌شود', () {
      final wheel = WheelModel.fromJson(const {
        'id': 3,
        'region': 4,
        'budget': {
          'budget_required': '6000000',
          'budget_held': '2000000',
          'budget_gap': '4000000',
          'funding_owner_type': 'region',
          'funding_owner_id': 4,
          'funding_owner_name': 'موسسهٔ شمال',
          'owner_balance': null,
          'owner_available_balance': null,
        },
        'segments': [
          {
            'id': 1,
            'title': 'برنده نشده',
            'reward_type': 'THANKS',
            'reward_value': null,
            'is_active': true,
          },
        ],
      });
      expect(wheel.region, 4);
      expect(wheel.budget.ownerType, 'region');
      expect(wheel.budget.ownerLabel, 'موسسه');
      expect(wheel.budget.owed, 6000000);
      expect(wheel.budget.held, 2000000);
      expect(wheel.budget.covered, isFalse);
      expect(wheel.budget.ownerAvailable, isNull);
      expect(wheel.segments.single.exposure, 0, reason: 'غیرریالی بلوک ندارد');
    });
  });
}
