// test/exam_purchase_gate_test.dart
//
// دو بخش: (۱) کد ماشین‌خوان TEST_PURCHASE_REQUIRED در ترجمهٔ مشترک خطاها
// شناخته شود و از DioException خام (بدون سرویس Commerce) بیرون بیاید؛
// (۲) ویزارد آزمون با همان کد پیام خشک ندهد، بلکه دیالوگ گیت را با CTA
// «خرید این آزمون» باز کند و آن CTA کاربر را به فهرست آزمون‌ها ببرد.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_purchase_gate.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';

DioException _dioErr(Object? apiError) => DioException(
      requestOptions: RequestOptions(path: '/api/personality-tests/results/create/'),
      response: Response(
        requestOptions: RequestOptions(path: 'x'),
        statusCode: 403,
      ),
      error: apiError,
    );

void main() {
  group('ترجمهٔ مشترک کد خرید آزمون', () {
    test('TEST_PURCHASE_REQUIRED گونهٔ خودش را دارد و گیت حساب می‌شود', () {
      expect(CommerceErrorHandler.kindOf('TEST_PURCHASE_REQUIRED'),
          CommerceErrorKind.testPurchase);
      expect(CommerceErrorHandler.isGateCode('TEST_PURCHASE_REQUIRED'), isTrue);
      // وگرنه‌ها نباید به اشتباه گیت خرید آزمون بخورند
      expect(CommerceErrorHandler.kindOf('SUBSCRIPTION_REQUIRED'),
          isNot(CommerceErrorKind.testPurchase));
      expect(CommerceErrorHandler.fallbackMessage('TEST_PURCHASE_REQUIRED'),
          contains('خرید'));
    });

    test('کد از ApiError خام پاسخ بیرون کشیده می‌شود', () {
      final code = CommerceErrorHandler.codeFrom(_dioErr(ApiError(
        message: 'برای شرکت در این آزمون ابتدا آن را خریداری کنید.',
        errors: const {'code': 'TEST_PURCHASE_REQUIRED'},
      )));
      expect(code, 'TEST_PURCHASE_REQUIRED');
    });

    test('کد فهریشده (نرمال‌شده در ApiError.fromJson) هم خوانده می‌شود', () {
      final apiError = ApiError.fromJson(const {
        'message': 'خطا',
        'errors': {'code': 'TEST_PURCHASE_REQUIRED'},
      });
      expect(CommerceErrorHandler.codeFrom(_dioErr(apiError)),
          'TEST_PURCHASE_REQUIRED');
    });

    test('بدون ApiError کدی ساخته نمی‌شود', () {
      expect(CommerceErrorHandler.codeFrom(_dioErr(null)), isEmpty);
      expect(CommerceErrorHandler.isGateCode(''), isFalse);
    });
  });

  group('رفتار ویزارد هنگام ثبت بدون دسترسی', () {
    Future<GoRouter> mount(
      WidgetTester tester,
      Map<String, dynamic>? result,
      List<String> errors,
    ) async {
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  reportExamSubmitFailure(
                    context,
                    result,
                    setError: (String m) {
                      errors.add(m);
                    },
                  );
                },
                child: const Text('ثبت'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: examCatalogRoute,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('فهرست آزمون‌ها'))),
        ),
      ]);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('کد گیت، دیالوگ گیت را با CTA خرید آزمون باز می‌کند', (tester) async {
      final errors = <String>[];
      await mount(
        tester,
        {
          'error': 'برای شرکت در این آزمون ابتدا آن را خریداری کنید.',
          'error_code': 'TEST_PURCHASE_REQUIRED',
        },
        errors,
      );

      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      expect(find.text('این آزمون را نخریده‌اید'), findsOneWidget);
      expect(find.text('خرید این آزمون'), findsOneWidget);
      // پیام سرور جای متن پیش‌فرض را می‌گیرد
      expect(find.textContaining('ابتدا آن را خریداری کنید'), findsOneWidget);
      expect(errors, isEmpty);

      await tester.tap(find.text('خرید این آزمون'));
      await tester.pumpAndSettle();
      expect(find.text('فهرست آزمون‌ها'), findsOneWidget);
    });

    testWidgets('خطای معمولی درون همان ویزارد پیام می‌گیرد، نه دیالوگ',
        (tester) async {
      final errors = <String>[];
      await mount(
        tester,
        {'error': 'پاسخ‌های ناقص است', 'error_code': 'ANSWER_INCOMPLETE'},
        errors,
      );

      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      expect(find.text('خرید این آزمون'), findsNothing);
      expect(errors, ['پاسخ‌های ناقص است']);
    });

    testWidgets('پاسخ بی‌نتیجه همان پیام پیش‌فرض ویزارد را می‌گیرد', (tester) async {
      final errors = <String>[];
      await mount(tester, null, errors);

      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      expect(errors, ['خطا در ثبت آزمون']);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });
}
