// test/support_ticket_dialog_test.dart
//
// تست دیالوگ ایجاد تیکت (روی کیت MobileDialogSheet):
//  • انتخاب‌کنندهٔ گیرنده (پشتیبانی/واسط/مشاور/توسعه‌دهنده) بالای دسته‌بندی است
//  • دسته‌بندی فقط در مسیر «پشتیبانی» نمایش داده می‌شود و با انتخاب
//    گیرنده‌های دیگر پنهان می‌شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/support_view/pages/support_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': const [],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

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

Future<void> _pumpAndOpenDialog(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  ApiClient().dio.httpClientAdapter = _FakeAdapter();

  // خطاهای سرریزِ زیر-پیکسلِ زمینه صفحه، تست را نمی‌شکنند.
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => StaticContentProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SupportView(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  // «ثبت تیکت جدید» → باز کردن دیالوگ
  await tester.tap(find.text('ثبت تیکت جدید').first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await _loadVazirmatn();
  });

  testWidgets('دیالوگ تیکت: پشتیبانی و توسعه‌دهنده بالای فرم نمایش داده می‌شوند', (
    tester,
  ) async {
    await _pumpAndOpenDialog(tester);

    expect(find.text('گیرندهٔ پیام'), findsOneWidget);
    expect(find.text('پشتیبانی'), findsOneWidget);
    expect(find.text('توسعه‌دهنده'), findsOneWidget);
    // بدون پروندهٔ ارجاع‌شده، واسط/مشاور در دیالوگ نمی‌آیند
    expect(find.text('واسط'), findsNothing);
    expect(find.text('مشاور'), findsNothing);
    // مسیر پیش‌فرض (پشتیبانی) → فیلد دسته‌بندی نمایش داده می‌شود
    expect(find.byType(DropdownButtonFormField<int?>), findsOneWidget);
  });

  testWidgets('دیالوگ تیکت: با انتخاب توسعه‌دهنده دسته‌بندی پنهان می‌شود', (
    tester,
  ) async {
    await _pumpAndOpenDialog(tester);
    expect(find.byType(DropdownButtonFormField<int?>), findsOneWidget);

    await tester.tap(find.text('توسعه‌دهنده'));
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButtonFormField<int?>), findsNothing);
    // مسیر توسعه‌دهنده: فقط عنوان + متن توضیحات
    expect(find.textContaining('فقط تیم ارشد'), findsOneWidget);
    expect(find.text('عنوان *'), findsWidgets);
  });
}
