// test/subscription_capacity_error_codes_test.dart
//
// فاز ۹ — هر کدِ گیتِ تازهٔ بک‌اند باید در ترجمهٔ مشترک فلوتر گونهٔ خودش را
// بگیرد؛ وگرنه کاربر به‌جای دیالوگ «این را بخر»، پیام «خطایی رخ داد» می‌بیند.

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';

const _quotaCodes = [
  'SMS_QUOTA_EXCEEDED',
  'EXAM_REPORT_QUOTA_EXCEEDED',
  'AI_CHAT_QUOTA_EXCEEDED',
  'AI_COMPARE_QUOTA_EXCEEDED',
  'WHEEL_SPIN_QUOTA_EXCEEDED',
];

const _capacityCodes = [
  'SEAT_CAPACITY_EXCEEDED',
  'ROLE_CAPACITY_EXCEEDED',
  'APPLICANT_CAPACITY_EXCEEDED',
  'CASE_CAPACITY_EXCEEDED',
  'CENTER_CAPACITY_EXCEEDED',
  'FILE_SIZE_LIMIT_EXCEEDED',
];

void main() {
  group('کدهای سهمیهٔ تازه', () {
    test('همه به گونهٔ «سهمیه تمام شده» می‌رسند و گیت حساب می‌شوند', () {
      for (final code in _quotaCodes) {
        expect(CommerceErrorHandler.kindOf(code),
            CommerceErrorKind.quotaExceeded,
            reason: code);
        expect(CommerceErrorHandler.isGateCode(code), isTrue, reason: code);
      }
    });
  });

  group('کدهای سقف ظرفیتی', () {
    test('پر شدن سقف هم دیالوگ ارتقاء را باز می‌کند، نه پیام عمومی', () {
      for (final code in _capacityCodes) {
        expect(CommerceErrorHandler.kindOf(code),
            CommerceErrorKind.quotaExceeded,
            reason: code);
        expect(CommerceErrorHandler.fallbackMessage(code), isNot(contains('تلاش')),
            reason: code);
      }
    });

    test('کلید بولیِ «پروفایل کامل» گونهٔ دسترسی دارد', () {
      expect(CommerceErrorHandler.kindOf('FULL_PROFILE_NOT_GRANTED'),
          CommerceErrorKind.subscriptionGate);
      expect(CommerceErrorHandler.isGateCode('FULL_PROFILE_NOT_GRANTED'), isTrue);
    });
  });
}
