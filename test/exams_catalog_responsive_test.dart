// test/exams_catalog_responsive_test.dart
//
// تست صفحهٔ «لیست آزمون‌های شخصیت» با همان قرارداد صفحهٔ دوره‌ها:
//   - عرض ۱۵۳۶ (دسکتاپ) → سایدبار «دسته‌بندی آزمون‌ها» + «فیلترهای بیشتر»،
//     کارت‌های لیستی، پیجینیشن شماره‌دار، جستجو و سوییچ لیست/گرید
//   - عرض ۴۳۰ (موبایل) → نوار نوع + نوار فیلتر + کارت افقی
// داده از Dio ساختگی (بدون شبکه) می‌آید — الگوی
// courses_desktop_responsive_test.dart.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/personality_test_list_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

const _typeCodes = ['NEO', 'CATTELL', 'PMC', 'EPI', 'OTHER'];
const _typeLabels = ['نئو', 'کتل', 'پرسشنامه مادران', 'اپی', 'سایر'];

/// ۷ آزمون — تا صفحه‌بندی دسکتاپ (۶ تایی) دو صفحه شود.
List<Map<String, dynamic>> _examPayload({
  bool firstOwned = false,
  bool coveredFourth = false,
}) => [
  for (var i = 0; i < 7; i++)
    {
      'id': 101 + i,
      'name': 'آزمون تستی ${i + 1}',
      'exam_type': _typeCodes[i % 5],
      'exam_type_display': _typeLabels[i % 5],
      'description': 'توضیح کوتاه آزمون ${i + 1}',
      'question_count': 40 + i * 10,
      'price': '${(i + 1) * 100000}',
      'is_free': false,
      'has_access': firstOwned && i == 0,
      'subscription_covered': coveredFourth && i == 3,
    },
];

class _ExamsAdapter implements HttpClientAdapter {
  _ExamsAdapter(this.payload);

  final List<Map<String, dynamic>> payload;
  final paths = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': payload}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _SignedInAuth extends AuthProvider {
  @override
  UserModel? get user => UserModel(
    id: 7,
    username: 'customer',
    email: 'c@example.com',
    dateJoined: DateTime(2024),
  );
}

GoRouter _router() => GoRouter(
  initialLocation: '/personality-tests/exams',
  routes: [
    GoRoute(
      path: '/personality-tests/exams',
      builder: (context, state) =>
          const Scaffold(body: PersonalityTestListView()),
    ),
    for (final p in const [
      '/personality-tests/neo',
      '/personality-tests/cattell',
      '/personality-tests/pmc',
      '/personality-tests/epi',
      '/customer-dashboard/cart',
    ])
      GoRoute(
        path: p,
        builder: (context, state) =>
            Scaffold(body: Center(child: Text('page:${state.uri.path}'))),
      ),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  required List<Map<String, dynamic>> payload,
  CartProvider? cart,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  ApiClient().dio.httpClientAdapter = _ExamsAdapter(payload);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _SignedInAuth()),
        ChangeNotifierProvider.value(value: cart ?? CartProvider()),
      ],
      child: MaterialApp.router(routerConfig: _router()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await _loadVazirmatn();
  });

  testWidgets('دسکتاپ ۱۵۳۶px: سایدبار + کارت‌ها + پیجینیشن', (tester) async {
    await _pump(tester, const Size(1536, 2200), payload: _examPayload());

    expect(tester.takeException(), isNull);
    expect(find.text('دسته‌بندی آزمون‌ها'), findsOneWidget);
    expect(find.text('فیلترهای بیشتر'), findsOneWidget);
    expect(find.text('اعمال فیلترها'), findsOneWidget);
    expect(find.text('همه آزمون‌ها'), findsWidgets);
    // ۶ آزمون اولِ مرتب‌شده (۷ تا ۲ نهایی) + آزمون هفتم در صفحهٔ بعد
    expect(find.text('آزمون تستی 1'), findsNothing);
    expect(find.text('نمایش ۱ تا ۶ از ۷ آزمون'), findsOneWidget);
    expect(find.text('افزودن به سبد خرید'), findsNWidgets(6));
  });

  testWidgets('دسکتاپ: صفحهٔ ۲ فقط آخرین آزمون را نشان می‌دهد', (tester) async {
    await _pump(tester, const Size(1536, 2200), payload: _examPayload());

    await tester.tap(find.text('۲'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('نمایش ۷ تا ۷ از ۷ آزمون'), findsOneWidget);
    expect(find.text('آزمون تستی 7'), findsNothing);
    expect(find.text('آزمون تستی 1'), findsOneWidget);
  });

  testWidgets('دسکتاپ: انتخاب نوع از سایدبار لیست را کوتاه می‌کند', (
    tester,
  ) async {
    await _pump(tester, const Size(1536, 2200), payload: _examPayload());

    // برچسب نوع هم در کارت هست → فقط ردیف سایدبار (InkWell) را می‌زنیم
    await tester.tap(
      find.ancestor(of: find.text('سایر'), matching: find.byType(InkWell)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // OTHER فقط id=105 (آزمون تستی 5)
    expect(find.text('نمایش ۱ تا ۱ از ۱ آزمون'), findsOneWidget);
    expect(find.text('آزمون تستی 5'), findsOneWidget);
    expect(find.text('آزمون تستی 6'), findsNothing);
  });

  testWidgets('دسکتاپ: سوییچ گرید و جستجوی متنی', (tester) async {
    await _pump(tester, const Size(1536, 2200), payload: _examPayload());

    await tester.tap(find.byKey(const ValueKey('exams-view-grid')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField).first, 'آزمون تستی 3');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // متن جستجو خودش هم یک Text در TextField است → نتیجه را از شمارش می‌گیریم
    expect(find.text('نمایش ۱ تا ۱ از ۱ آزمون'), findsOneWidget);
    expect(find.text('آزمون تستی 2'), findsNothing);
  });

  testWidgets(
    'دسکتاپ: آزمون خریداری‌شده «شروع آزمون» می‌شود و ویزارد را باز می‌کند',
    (tester) async {
      await _pump(
        tester,
        const Size(1536, 2200),
        payload: _examPayload(firstOwned: true),
      );

      // صفحهٔ ۲ تا آزمون id=101 (خریداری‌شده) دیده شود
      await tester.tap(find.text('۲'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('شروع آزمون'), findsOneWidget);
      await tester.tap(find.text('شروع آزمون'));
      await tester.pumpAndSettle();
      expect(find.text('page:/personality-tests/neo'), findsOneWidget);
    },
  );

  testWidgets('دسکتاپ: پوشش اشتراک برچسب «با اشتراک شما» می‌گیرد', (
    tester,
  ) async {
    await _pump(
      tester,
      const Size(1536, 2200),
      payload: _examPayload(coveredFourth: true),
    );

    expect(find.text('با اشتراک شما'), findsOneWidget);
  });

  testWidgets('موبایل ۴۳۰px: نوار نوع + فیلترها، بدون سایدبار دسکتاپ', (
    tester,
  ) async {
    await _pump(tester, const Size(430, 1000), payload: _examPayload());

    expect(tester.takeException(), isNull);
    expect(find.text('دسته‌بندی آزمون‌ها'), findsNothing);
    expect(find.text('همه آزمون‌ها'), findsWidgets);
    expect(find.text('فیلترها'), findsWidgets);
    expect(find.text('مرتب‌سازی'), findsWidgets);
    expect(find.text('آزمون تستی 7'), findsOneWidget);
    expect(find.text('به انتهای لیست رسیدید.'), findsOneWidget);
  });

  testWidgets('موبایل: افزودن به سبد، دکمه را به «در سبد خرید» عوض می‌کند', (
    tester,
  ) async {
    final cart = CartProvider();
    await _pump(
      tester,
      const Size(430, 1000),
      payload: _examPayload(),
      cart: cart,
    );

    await tester.tap(
      find.text('افزودن به سبد خرید').first,
      warnIfMissed: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(cart.isTestInCart(107), isTrue);
    expect(find.text('در سبد خرید'), findsWidgets);
  });

  testWidgets('بدون داده: پیام خالی و بدون استثنا', (tester) async {
    await _pump(tester, const Size(1536, 2200), payload: const []);

    expect(tester.takeException(), isNull);
    expect(find.text('آزمونی با این مشخصات پیدا نشد.'), findsOneWidget);
    expect(find.text('آزمونی ثبت نشده است.'), findsOneWidget);
  });
}
