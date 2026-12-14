// test/auth_signup_tabs_test.dart

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/authentication/pages/complete_profile_view.dart';
import 'package:smart_admin_app/shared/authentication/pages/signin_view.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_mode_tabs.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/brand_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:provider/provider.dart';

Widget _withProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => BrandProvider()),
    ],
    child: child,
  );
}

Future<void> _pump(WidgetTester tester, Widget page, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _withProviders(MaterialApp(home: page)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpRouter(
  WidgetTester tester, {
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/authentication/signin',
    routes: [
      GoRoute(
        path: '/authentication/signin',
        builder: (_, _) => const SigninView(),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (_, _) => Scaffold(
          body: Column(
            children: [
              LoginModeTabs(
                selected: AuthFlow.signup,
                onSelected: (_) {},
              ),
              const Text('complete-profile-form'),
            ],
          ),
        ),
      ),
      GoRoute(
        path: '/fallback-login',
        builder: (_, _) => const Scaffold(
          body: Text('fallback-login-form'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    _withProviders(MaterialApp.router(routerConfig: router)),
  );
  await tester.pumpAndSettle();
}

class _PreSignupAdapter implements HttpClientAdapter {
  _PreSignupAdapter(this.payload, this.status);

  final Map<String, dynamic> payload;
  final int status;
  String? path;
  Object? sentBody;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    path = options.path;
    sentBody = options.data;
    return ResponseBody.fromString(
      jsonEncode(payload),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        Headers.contentLengthHeader: [
          utf8.encode(jsonEncode(payload)).length.toString(),
        ],
      },
    );
  }
}

void main() {
  setUpAll(() {
    FlutterSecureStorage.setMockInitialValues({});
    final loader = FontLoader('Vazirmatn');
    loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf'));
    return loader.load();
  });

  test('preSignup: مسیر/بدنهٔ درست و نشست pre_auth بدون تأیید شماره', () async {
    final adapter = _PreSignupAdapter(
      {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {
          'user_type': 'pre_auth',
          'access': 'pre-auth-jwt',
          'phone': '09120001234',
          'phone_verified': false,
        },
      },
      200,
    );
    ApiClient().dio.httpClientAdapter = adapter;

    final auth = AuthProvider();
    expect(await auth.preSignup('09120001234'), isTrue);
    expect(adapter.path, endsWith('customers/auth/pre-signup/'));
    expect(adapter.sentBody, {'phone_number': '09120001234'});
    expect(auth.userType, 'pre_auth');
    expect(auth.phoneNumber, '09120001234');
    expect(auth.errorMessage, isNull);
    expect(
      await const FlutterSecureStorage().read(key: 'customer_access_token'),
      'pre-auth-jwt',
    );
  });

  test('preSignup: خطای ۴۰۹ «شماره قبلاً ثبت شده» به پیام تبدیل می‌شود',
      () async {
    ApiClient().dio.httpClientAdapter = _PreSignupAdapter(
      {
        'success': false,
        'status_code': 409,
        'message': 'این شماره قبلاً در سامانه ثبت شده است.',
        'data': null,
      },
      409,
    );

    final auth = AuthProvider();
    expect(await auth.preSignup('09120001234'), isFalse);
    expect(auth.errorMessage, contains('قبلاً در سامانه ثبت شده'));
    expect(auth.userType, isNot('pre_auth'));
  });

  testWidgets('دسکتاپ: کارت ورود جانا، لوگو، شعار و لینک در پشتی',
      (tester) async {
    await _pumpRouter(tester, size: const Size(1600, 900));

    expect(find.byKey(const Key('authModeTabs')), findsOneWidget);
    expect(find.text('به جانا خوش آمدی'), findsOneWidget);
    expect(find.text('ورود / عضویت'), findsNothing);
    expect(find.text('دریافت کد ورود'), findsOneWidget);
    expect(find.byKey(const Key('phoneField')), findsOneWidget);
    expect(find.byKey(const Key('fallbackLoginLink')), findsOneWidget);
    expect(find.text('کد را دریافت نکردم'), findsOneWidget);
    expect(find.byKey(const Key('downloadStoreLinksDesktop')), findsOneWidget);
    expect(find.byKey(const Key('downloadApkLink')), findsOneWidget);
    expect(find.byKey(const Key('downloadIosLink')), findsOneWidget);
    expect(find.text('دانلود اپلیکیشن'), findsOneWidget);
    expect(find.text('اندروید'), findsOneWidget);
    expect(find.text('iOS'), findsOneWidget);
    expect(find.byKey(const Key('loginDesktopBrandLogo')), findsOneWidget);
    expect(find.byKey(const Key('loginDesktopSlogan')), findsOneWidget);
    expect(
      find.textContaining('انتخابی آگاهانه در مسیر هوشمند'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('fallbackLoginLink')));
    await tester.pumpAndSettle();
    // بدون تعویض روت — فقط محتوای باکس
    expect(find.byKey(const Key('fallbackLoginForm')), findsOneWidget);
    expect(find.text('ورود جایگزین با کد ملی'), findsOneWidget);
    expect(find.byKey(const Key('backToOtpLink')), findsOneWidget);
  });

  testWidgets('دسکتاپ: تب ثبت‌نام فقط محتوای باکس را عوض می‌کند', (tester) async {
    await _pumpRouter(tester, size: const Size(1600, 900));

    await tester.tap(find.byKey(const Key('authTab_signup')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('completeProfileForm')), findsOneWidget);
    expect(find.text('اطلاعات فردی'), findsOneWidget);
    expect(find.byKey(const Key('authModeTabs')), findsOneWidget);
    expect(find.byKey(const Key('loginDesktopBrandLogo')), findsOneWidget);
  });

  testWidgets('صفحه ثبت‌نام: تب ورود/ثبت‌نام همیشه دیده می‌شود', (tester) async {
    await _pump(tester, const CompleteProfileView(), const Size(1600, 900));
    expect(find.byKey(const Key('authModeTabs')), findsOneWidget);
    expect(find.byKey(const Key('authTab_signup')), findsOneWidget);
    expect(find.byKey(const Key('authTab_login')), findsOneWidget);
  });

  testWidgets('موبایل: هیرو آبی + کات‌اوت + کارت سفید سبک دیجی‌پی',
      (tester) async {
    const size = Size(400, 860);
    await _pump(tester, const SigninView(), size);

    expect(find.byKey(const Key('loginSheet')), findsOneWidget);
    expect(find.byKey(const Key('loginCard')), findsOneWidget);
    expect(find.byKey(const Key('loginHeroArt')), findsOneWidget);
    expect(find.byKey(const Key('loginHeroArtImage')), findsOneWidget);
    expect(find.byKey(const Key('loginHeroBrand')), findsOneWidget);
    expect(find.byKey(const Key('downloadStoreLinksMobile')), findsOneWidget);
    expect(find.text('اندروید'), findsOneWidget);
    expect(find.text('iOS'), findsOneWidget);
    expect(find.text('iOS'), findsOneWidget);
    expect(
      find.textContaining('انتخابی آگاهانه در مسیر هوشمند'),
      findsOneWidget,
    );
    expect(find.text('خوش آمدید!'), findsOneWidget);
    expect(find.text('شماره موبایل'), findsOneWidget);
    expect(find.byKey(const Key('phoneField')), findsOneWidget);
    expect(find.text('قبول شرایط و ادامه'), findsOneWidget);
    expect(find.byKey(const Key('authModeTabs')), findsOneWidget);
    expect(find.byKey(const Key('fallbackLoginLink')), findsOneWidget);
    expect(find.text('کد را دریافت نکردم'), findsOneWidget);
    expect(find.text('قوانین و حریم خصوصی'), findsNothing);
    expect(find.text('پشتیبانی'), findsNothing);
    expect(find.text('9:41'), findsNothing);
  });
}
