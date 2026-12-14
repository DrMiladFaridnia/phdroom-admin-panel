// pages/test/quota_error_toast_wire_test.dart
//
// بات ۲ — قرارداد «هیچ کد انگلیسی روی صفحه نمی‌آید»:
// بک‌اند پیام فارسی را در `message` و کد ماشین‌خوان را در `errors.code`
// می‌فرستد (§57). هر حلقهٔ «اولین رشتهٔ errors» همان کد را به کاربر نشان
// می‌دهد. این فایل هم ترجمهٔ مشترک را می‌آزماید و هم با خواندن سورس،
// گیت‌های فلوتر را به همان ترجمه وصل نگه می‌دارد.

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';

/// همان چیزی که اینترسپتور برای پاسخ `success:false` می‌سازد.
DioException _dio(Map<String, dynamic> body) {
  final apiError = ApiError.fromJson(body);
  return DioException(
    type: DioExceptionType.badResponse,
    error: apiError,
    response: Response(
      data: body,
      statusCode: 409,
      requestOptions: RequestOptions(path: '/x'),
    ),
    requestOptions: RequestOptions(path: '/x'),
  );
}

const _gateEnvelope = {
  'success': false,
  'message': 'سقف تعداد پروندهٔ این مرکز تکمیل شده است.',
  'errors': {'code': 'CASE_CAPACITY_EXCEEDED'},
};

void main() {
  group('isMachineCode — کد خام هرگز پیام کاربر نیست', () {
    test('کدهای واقعی بک‌اند ماشین‌خوان‌اند', () {
      for (final code in [
        'CASE_CAPACITY_EXCEEDED',
        'AI_CHAT_QUOTA_EXCEEDED',
        'SUBSCRIPTION_COOLDOWN',
        'PERMISSION_DENIED',
      ]) {
        expect(CommerceErrorHandler.isMachineCode(code), isTrue, reason: code);
      }
    });

    test('متن فارسی و جملهٔ لاتین کوچک پیام‌اند، نه کد', () {
      expect(CommerceErrorHandler.isMachineCode('نام تکراری است'), isFalse);
      expect(
        CommerceErrorHandler.isMachineCode('Field id must be an integer'),
        isFalse,
      );
      expect(CommerceErrorHandler.isMachineCode(''), isFalse);
    });
  });

  group('formErrorText — ترتیب اولویت پیام', () {
    test('پاکت کد+پیام: پیام فارسی سرور برنده است', () {
      expect(
        CommerceErrorHandler.formErrorText(
          _gateEnvelope['message'],
          _gateEnvelope['errors'],
          fallback: 'خطا در ارسال فرم',
        ),
        'سقف تعداد پروندهٔ این مرکز تکمیل شده است.',
      );
    });

    test('بدون پیام سرور: کد ترجمه می‌شود، نه اینکه خام چاپ شود', () {
      final text = CommerceErrorHandler.formErrorText(null, {
        'code': 'AI_CHAT_QUOTA_EXCEEDED',
      }, fallback: 'خطا');
      expect(text, isNot(contains('AI_CHAT')));
      expect(
        text,
        CommerceErrorHandler.fallbackMessage('AI_CHAT_QUOTA_EXCEEDED'),
      );
    });

    test('خطای فیلدیِ خوانا بر پیام عمومی و بر کد اولویت دارد', () {
      expect(
        CommerceErrorHandler.formErrorText('خطایی رخ داد', {
          'code': 'ROLE_CAPACITY_EXCEEDED',
          'name': ['این نام تکراری است'],
        }, fallback: 'خطا'),
        'این نام تکراری است',
      );
    });

    test('خطای فیلدی تودرتو هم پیداست', () {
      expect(
        CommerceErrorHandler.formErrorText(null, {
          'code': 'X_FAILED',
          'detail': {
            'address': ['نشانی نامعتبر است'],
          },
        }, fallback: 'خطا'),
        'نشانی نامعتبر است',
      );
    });

    test('فیلدی که مقدارش خودش کد است پیام ساخته نمی‌شود', () {
      expect(
        CommerceErrorHandler.formErrorText('', {
          'code': 'SEAT_CAPACITY_EXCEEDED',
          'non_field_errors': ['SEAT_CAPACITY_EXCEEDED'],
        }, fallback: 'خطا در ذخیره'),
        CommerceErrorHandler.fallbackMessage('SEAT_CAPACITY_EXCEEDED'),
      );
    });

    test('هیچ چیز خواندنی نبود: fallback فارسی', () {
      expect(
        CommerceErrorHandler.formErrorText(
          null,
          null,
          fallback: 'خطا در ذخیره',
        ),
        'خطا در ذخیره',
      );
      expect(
        CommerceErrorHandler.formErrorText(
          'SUBSCRIPTION_QUOTA_EXCEEDED',
          {},
          fallback: 'خطا در ذخیره',
        ),
        'خطا در ذخیره',
      );
    });

    test('از دل ApiError واقعیِ همان پاکت هم کد روی صفحه نمی‌آید', () {
      final apiError = ApiError.fromJson(_gateEnvelope);
      final text = CommerceErrorHandler.formErrorText(
        apiError.message,
        apiError.errors,
        fallback: 'خطا در ارسال فرم',
      );
      expect(text, contains('تکمیل شده'));
      expect(text, isNot(contains('CASE_CAPACITY')));
    });
  });

  group('aiRetryFor — کد گیت دوباره تلاش نمی‌کند', () {
    test('سهمیهٔ تمام‌شده: پیام فارسی + retry=false', () {
      final r = CommerceErrorHandler.aiRetryFor(
        _dio({
          'message': 'سهمیه گفتگوی شما تمام شد.',
          'errors': {'code': 'AI_CHAT_QUOTA_EXCEEDED'},
        }),
      );
      expect(r.retry, isFalse);
      expect(r.message, 'سهمیه گفتگوی شما تمام شد.');
    });

    test('خطای شبکهٔ بی‌کد: تلاش مجاز است', () {
      final r = CommerceErrorHandler.aiRetryFor(
        DioException(
          type: DioExceptionType.connectionTimeout,
          requestOptions: RequestOptions(path: '/x'),
        ),
      );
      expect(r.retry, isTrue);
      expect(r.message, contains('دوباره'));
    });

    test('codeFrom هم کدِ لیستی و هم رشته‌ای را می‌خواند', () {
      expect(
        CommerceErrorHandler.codeFrom(_dio(_gateEnvelope)),
        'CASE_CAPACITY_EXCEEDED',
      );
      expect(
        CommerceErrorHandler.codeFrom(
          _dio({
            'message': 'x',
            'errors': {
              'code': ['FULL_PROFILE_NOT_GRANTED'],
            },
          }),
        ),
        'FULL_PROFILE_NOT_GRANTED',
      );
    });
  });

  group('isDisplayable — متن خام فنی هرگز به کاربر نمی‌رسد', () {
    test('repr ساختاردارِ خطای JWT (همان باگ گزارش هوش مصنوعی) رد می‌شود', () {
      for (final raw in <Object?>[
        "{['token_not_valid']: 'x', 'token_type': ErrorDetail(string='access')}",
        'ErrorDetail(string=\'access\', code=\'token_not_valid\')',
        "[{'token_class': ErrorDetail(string='AccessToken')}],",
        'SUBSCRIPTION_COOLDOWN',
        '',
        '   ',
        null,
        42,
        <String>['a'],
      ]) {
        expect(CommerceErrorHandler.isDisplayable(raw), isFalse, reason: '$raw');
      }
    });

    test('متن خوانا (فارسی یا جملهٔ فنیِ یک‌خطی) قبول می‌شود', () {
      expect(
        CommerceErrorHandler.isDisplayable(
            'توکن داده شده برای هیچ نوع توکنی معتبر نمی‌باشد.'),
        isTrue,
      );
      expect(
        CommerceErrorHandler.isDisplayable('Field id must be an integer'),
        isTrue,
      );
    });

    test('message خامِ ساختاردار → پیام fallback فارسی، نه چاپ متن', () {
      final text = CommerceErrorHandler.formErrorText(
        "{['token_not_valid']: ErrorDetail(string='x')}",
        null,
        fallback: 'خطا در برقراری ارتباط با موتور هوشمند',
      );
      expect(text, 'خطا در برقراری ارتباط با موتور هوشمند');
    });

    test('پیام سرور در کارت گزارش AI از همان گدای عبور می‌کند', () {
      final source = File(
        'lib/app/pages/customer/smart_match_dashboard/smart_match_dashboard_view.dart',
      ).readAsStringSync();
      expect(source, contains('CommerceErrorHandler.formErrorText'));
    });
  });

  group('تب سابقهٔ جستجو — دکمهٔ «مشاهده جزییات»', () {
    test('هر دو کارت (دسکتاپ/موبایل) به دیالوگ مشترک وصل‌اند', () {
      for (final path in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, contains("import 'search_history_details.dart';"),
            reason: path);
        expect(
          source,
          contains('showSearchHistoryCandidateDetails(context, candidates[i])'),
          reason: path,
        );
        expect(source, contains('مشاهده جزییات'), reason: path);
      }
    });

    test('دیالوگ فقط دادهٔ اسنپ‌شاتِ گیت‌شده را نشان می‌دهد (بدون درخواست جدید)', () {
      final source = File(
        'lib/app/pages/matchmaking/views/search_history_details.dart',
      ).readAsStringSync();
      expect(source, contains('showAdminDialog'));
      for (final client in ['Dio(', 'ApiClient', 'get(', 'post(']) {
        expect(source, isNot(contains(client)), reason: client);
      }
    });
  });

  group('گیت‌های فلوتر به ترجمهٔ مشترک وصل‌اند', () {
    test('سرویس گفتگو کد ماشین‌خوان را در پاکت خطا می‌گذارد', () {
      final source = File(
        'lib/app/pages/matchmaking/ai_chat/services/ai_chat_service.dart',
      ).readAsStringSync();
      expect(source, contains('CommerceErrorHandler.codeFrom'));
      expect(source, contains("'code': code"));
    });

    test('صفحهٔ گفتگو کد گیت را به دیالوگ اشتراک می‌برد، نه «خطا: …»', () {
      final source = File(
        'lib/app/pages/matchmaking/ai_chat/views/ai_chat_view.dart',
      ).readAsStringSync();
      expect(source, contains('CommerceErrorHandler.isGateCode'));
      expect(source, contains('showSubscriptionGateDialog'));
      expect(source, contains('matchmaking.ai_chat'));
      expect(source, isNot(contains("'خطا: ")));
      expect(source, isNot(contains('خطا در ارسال پیام: \$e')));
    });

    test('هر سه ویزارد فرم موبایل/دسکتاپ کد سقف پرونده را می‌شناسند', () {
      for (final path in [
        'lib/app/pages/customer/path_wizard_view.dart',
        'lib/app/pages/customer/matchmaking_mobile_wizard_view.dart',
        'lib/app/pages/forms_page/matchmaking_wizard/matchmaking_wizard_view.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, contains('_provider.errorCode'), reason: path);
        expect(
          source,
          contains('CommerceErrorHandler.isGateCode'),
          reason: path,
        );
        expect(source, contains('matchmaking.case_quota'), reason: path);
      }
    });

    test('پروایدر فرم، کد را از پیام فارسی جدا نگه می‌دارد', () {
      final source = File(
        'lib/app/providers/matchmaking/matchmaking_form_provider.dart',
      ).readAsStringSync();
      expect(source, contains('String get errorCode'));
      expect(source, contains('setResponseError'));
      expect(source, contains('CommerceErrorHandler.formErrorText'));
      // حلقهٔ قدیمی نباید کد را به‌عنوان پیام اولین رشته بردارد
      expect(source, contains("if (key == 'code') continue;"));
    });

    test('سقف چرخش گردونه دیالوگ گیت را باز می‌کند', () {
      for (final path in [
        'lib/app/pages/customer/lucky_wheel_today_mobile_view.dart',
        'lib/app/pages/customer/autumn_wheel_mobile_view.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, contains('isGateCode(res.code)'), reason: path);
        expect(source, contains('campaigns.wheel_spin'), reason: path);
      }
    });

    test('گزارش مقایسهٔ هوشمند (مرکز-مالک) CTA خرید مشتری ندارد', () {
      final source = File(
        'lib/app/pages/customer/smart_match_dashboard/smart_match_dashboard_view.dart',
      ).readAsStringSync();
      expect(source, contains('matchmaking.ai_compare'));
      expect(source, contains('allowPurchaseCta: false'));
    });

    test('هیچ فایل منبعی errors[\'code\'] را بی‌ترجمه به کاربر نمی‌دهد', () {
      // این دو فقط «کد را از پاکت بیرون می‌کشند» و پیامی نمی‌سازند.
      const extractors = {
        'lib/app/services/services/matchmaking/acquaintance_service.dart',
        'lib/app/services/services/matchmaking/smart_match_service.dart',
      };
      final offenders = <String>[];
      for (final entity in Directory('lib/app').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll(r'\', '/');
        final body = entity.readAsStringSync();
        if (!body.contains("errors['code']")) continue;
        if (extractors.contains(path)) continue;
        if (body.contains('fallbackMessage') ||
            body.contains('formErrorText') ||
            body.contains('codeFrom') ||
            body.contains('isMachineCode')) {
          continue;
        }
        offenders.add(path);
      }
      expect(offenders, isEmpty);
    });
  });
}
