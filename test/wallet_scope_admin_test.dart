// تست صفحهٔ «کیف‌پول من و سازمان».

// پوشش (§52/§53 + §135):
//  - هر سه دامنه همان صفحهٔ «کیف پول من» هستند — در این صفحه جدول نیست
//  - سرور فقط «من» را داده باشد → کنترل بالا یک دکمه است، نه تب
//  - با تب مرکز/منطقه داده از endpoint ادمینِ همان دامنه می‌آید:
//    کیف‌پول از `wallet/admin/scope/`، تراکنش‌ها از `wallet/admin/transactions/`
//    با فیلتر همان کیف‌پول، و اشتراک‌ها از `subscriptions/admin/scope/`
//  - «تعدیل» در این صفحه نیست — حتی وقتی سرور اجازه‌اش می‌دهد (§78–§83)
//
// درخواست‌ها از همان سرویس‌های واقعی صفحه می‌روند؛ فقط آداپتور Dio جعل می‌شود.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/my_wallet_desktop_view/pages/my_wallet_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_scope_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// هندلر جعلی یک مسیر: هم تابع sync و هم async پذیرفته می‌شود.
typedef _Serve = FutureOr<Object?> Function(RequestOptions options);

class _FakeAdapter implements HttpClientAdapter {
  final _Serve build;
  final List<RequestOptions> calls = [];

  _FakeAdapter(this.build);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    final Object? body = await build(options);
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': body,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

/// کیف‌پول خودِ کاربر — ردیف تب «من».
Map<String, dynamic> _myWallet({int balance = 250000}) => {
      'id': 63,
      'owner_type': 'user',
      'owner_id': 9,
      'owner_label': 'مدیر مرکز',
      'balance': '$balance',
      'blocked_amount': '0',
      'available_balance': '$balance',
      'currency': 'IRT',
      'status': 'ACTIVE',
      'center_id': null,
      'region_id': null,
      'last_transaction_at': null,
    };

/// کیف‌پول مرکز — همان دامنه، ردیفِ مالِ مرکز (§52).
Map<String, dynamic> _centerWallet({int balance = 480000}) => {
      'id': 64,
      'owner_type': 'center',
      'owner_id': 4,
      'owner_label': 'مرکز الف',
      'balance': '$balance',
      'blocked_amount': '0',
      'available_balance': '$balance',
      'currency': 'IRT',
      'status': 'ACTIVE',
      'center_id': 4,
      'region_id': null,
      'last_transaction_at': null,
    };

Map<String, dynamic> _regionWallet({int balance = 900000}) => {
      'id': 77,
      'owner_type': 'region',
      'owner_id': 3,
      'owner_label': 'موسسه یک',
      'balance': '$balance',
      'blocked_amount': '0',
      'available_balance': '$balance',
      'currency': 'IRT',
      'status': 'ACTIVE',
      'center_id': null,
      'region_id': 3,
      'last_transaction_at': null,
    };

Map<String, dynamic> _scopeData({
  required String mode,
  required List<Map<String, dynamic>> targets,
  bool adjustable = false,
  Map<String, dynamic>? wallet,
  int? regionId,
  List<Map<String, dynamic>> members = const [],
}) =>
    {
      'mode': mode,
      'adjustable': adjustable,
      'wallet': wallet,
      'region_id': regionId,
      'aggregate': {
        'wallet_count': members.isEmpty ? 1 : members.length,
        'balance': '250000',
        'blocked_amount': '0',
        'available_balance': '250000',
      },
      'members': members,
      'targets': targets,
    };

Map<String, dynamic> _pagedTx() => {
      'results': const [
        {
          'id': 1,
          'wallet': 63,
          'amount': '250000',
          'transaction_type': 'CREDIT',
          'category': 'TOPUP',
          'status': 'COMPLETED',
          'created_at': '2026-09-12T10:00:00Z',
        },
      ],
      'count': 1,
      'total_pages': 1,
      'current_page': 1,
      'has_next': false,
      'has_previous': false,
    };

/// اشتراک‌های همان سازمان — همان قالب `my/` (§52/§53).
Map<String, dynamic> _orgSubScope(RequestOptions o) => {
      'mode': o.queryParameters['mode'],
      'owner_id': 4,
      'owner_label': 'مرکز الف',
      'subscriptions': const [
        {
          'id': 7,
          'plan': 5,
          'plan_title': 'اشتراک مرکز',
          'status': 'ACTIVE',
          'remaining_days': 10,
        },
      ],
      'features': const [
        {
          'code': 'matchmaking.smart_search',
          'title': 'جستجو',
          'remaining': '2',
          'unlimited': false,
        },
      ],
      'usage': const [
        {'subscription_id': 7, 'plan': 5, 'usages': []},
      ],
    };

const List<Map<String, dynamic>> _orgTargets = [
  {'kind': 'me', 'id': null, 'label': 'کیف پول من', 'can_adjust': true},
  {'kind': 'center', 'id': 4, 'label': 'مرکز الف', 'can_adjust': false},
];

const Map<String, dynamic> _regionTarget = {
  'kind': 'region',
  'id': 3,
  'label': 'موسسه یک',
  'can_adjust': false,
};

/// دامنهٔ کاملِ یک «مدیر منطقه»: من + مرکز + منطقه.
const List<Map<String, dynamic>> _allTargets = [..._orgTargets, _regionTarget];

/// مسیر دامنهٔ «من و سازمان» را به تست می‌سپارد؛ بقیهٔ درخواست‌ها همان
/// صفحهٔ «کیف پول من» هستند — مشتری از `api/v1/wallet/`، سازمان از `admin/`.
_Serve _routes(_Serve scope) => (o) {
      final p = o.path;
      if (p.endsWith('wallet/admin/scope/')) return scope(o);
      if (p.endsWith('wallet/admin/transactions/')) return _pagedTx();
      if (p.endsWith('subscriptions/admin/scope/')) return _orgSubScope(o);
      if (p.endsWith('wallet/transactions/')) return _pagedTx();
      if (p.endsWith('api/v1/wallet/')) return _myWallet();
      if (p.endsWith('subscriptions/my/')) return const [];
      return const [];
    };

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<_FakeAdapter> pump(
    WidgetTester tester,
    _Serve build, {
    double width = 1560,
  }) async {
    tester.view.physicalSize = Size(width, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final adapter = _FakeAdapter(build);
    ApiClient().dio.httpClientAdapter = adapter;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
          ChangeNotifierProvider(create: (_) => WalletProvider()),
          ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ],
        child: const MaterialApp(home: WalletScopeAdminView()),
      ),
    );
    await tester.pumpAndSettle();
    return adapter;
  }

  List<RequestOptions> hits(List<RequestOptions> calls, String suffix) =>
      calls.where((c) => c.path.endsWith(suffix)).toList();

  testWidgets('تب «من» همان صفحهٔ کیف پول من است، نه جدول ادمین',
      (tester) async {
    await pump(
      tester,
      _routes((_) => _scopeData(
            mode: 'me',
            wallet: _myWallet(),
            adjustable: true,
            targets: const [
              {
                'kind': 'me', 'id': null, 'label': 'کیف پول من',
                'can_adjust': true
              },
            ],
          )),
    );

    expect(find.byType(MyWalletDesktopView), findsOneWidget);
    expect(find.byType(AdminTableBox), findsNothing);
    expect(find.text('آخرین تراکنش‌ها'), findsOneWidget);
    // دامنهٔ سازمانی نداریم → کنترل بالا یک دکمه است، نه تب
    expect(find.byType(SegmentedButton<String>), findsNothing);
  });

  testWidgets('تب مرکز: همان صفحهٔ ولت، با کیف‌پول و اشتراک مرکز',
      (tester) async {
    final adapter = await pump(
      tester,
      _routes((o) => o.queryParameters['mode'] == 'center'
          ? _scopeData(
              mode: 'center', wallet: _centerWallet(), targets: _orgTargets)
          : _scopeData(
              mode: 'me', wallet: _myWallet(), targets: _orgTargets)),
    );

    expect(find.byType(SegmentedButton<String>), findsOneWidget);
    await tester.tap(find.text('کیف\u{200c}پول مرکز'));
    await tester.pumpAndSettle();

    final scopeCalls = hits(adapter.calls, 'wallet/admin/scope/');
    expect(scopeCalls.last.queryParameters['mode'], 'center');
    expect(scopeCalls.last.queryParameters['center_id'], 4);

    // چیدمان عوض نشده — همان صفحهٔ «کیف پول من» (§135)
    expect(find.byType(MyWalletDesktopView), findsOneWidget);
    expect(find.byType(AdminTableBox), findsNothing);

    // تراکنش‌ها از مسیر ادمین و فقط برای کیف‌پول همان مرکز
    final txCalls = hits(adapter.calls, 'wallet/admin/transactions/');
    expect(txCalls, isNotEmpty);
    expect(txCalls.last.queryParameters['wallet'], 64);
    // ستون اشتراک‌ها هم مالِ همان سازمان است
    final subCalls = hits(adapter.calls, 'subscriptions/admin/scope/');
    expect(subCalls, isNotEmpty);
    expect(subCalls.last.queryParameters['mode'], 'center');
    expect(find.text('اشتراک مرکز'), findsOneWidget);

    // مسیر شارژ روی همین صفحه است؛ تعدیل هیچ‌جا نیست (§78–§83)
    expect(find.text('شارژ حساب'), findsOneWidget);
    expect(find.byTooltip('تعدیل موجودی'), findsNothing);
  });

  testWidgets('تب موسسه: کیف‌پول خودِ موسسه، بدون جدول مرکزها',
      (tester) async {
    final adapter = await pump(
      tester,
      _routes((o) => o.queryParameters['mode'] == 'region'
          ? _scopeData(
              mode: 'region',
              wallet: _regionWallet(),
              regionId: 3,
              targets: _allTargets,
              members: const [
                {
                  'wallet_id': 11,
                  'center_id': 4,
                  'center_name': 'مرکز الف',
                  'balance': '300000',
                  'blocked_amount': '0',
                  'available_balance': '300000',
                  'status': 'ACTIVE',
                },
                {
                  'wallet_id': 12,
                  'center_id': 5,
                  'center_name': 'مرکز ب',
                  'balance': '250000',
                  'blocked_amount': '20000',
                  'available_balance': '230000',
                  'status': 'ACTIVE',
                },
              ],
            )
          : _scopeData(
              mode: 'me', wallet: _myWallet(), targets: _allTargets)),
    );

    await tester.tap(find.text('کیف\u{200c}پول موسسه'));
    await tester.pumpAndSettle();

    final last =
        hits(adapter.calls, 'wallet/admin/scope/').last;
    expect(last.queryParameters['mode'], 'region');
    expect(last.queryParameters['region_id'], 3);

    final txCalls =
        hits(adapter.calls, 'wallet/admin/transactions/');
    expect(txCalls.last.queryParameters['wallet'], 77);

    expect(find.byType(MyWalletDesktopView), findsOneWidget);
    expect(find.byType(AdminTableBox), findsNothing);
    // فهرست مرکزهای منطقه حذف شده — §135
    expect(find.text('مرکز ب'), findsNothing);
    expect(find.byTooltip('تعدیل موجودی'), findsNothing);
  });

  testWidgets('مدیریت کل هم در این صفحه تعدیل نمی‌بیند', (tester) async {
    await pump(
      tester,
      _routes((o) => o.queryParameters['mode'] == 'center'
          ? _scopeData(
              mode: 'center',
              wallet: _centerWallet(),
              adjustable: true,
              targets: [
                ..._orgTargets.take(1),
                {..._orgTargets[1], 'can_adjust': true},
              ],
            )
          : _scopeData(
              mode: 'me',
              wallet: _myWallet(),
              adjustable: true,
              targets: _orgTargets)),
    );

    await tester.tap(find.text('کیف\u{200c}پول مرکز'));
    await tester.pumpAndSettle();

    expect(find.byType(MyWalletDesktopView), findsOneWidget);
    expect(find.byTooltip('تعدیل موجودی'), findsNothing);
    expect(find.byTooltip('جزئیات'), findsNothing);
  });
}
