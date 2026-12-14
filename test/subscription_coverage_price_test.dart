// test/subscription_coverage_price_test.dart
//
// پوشش اشتراک دادهٔ سرور است: قیمت حفظ می‌شود، «حساب نشدن» را سرور اعلام
// می‌کند (subscription_covered) — و دورهٔ رایگان برچسب پوشش نمی‌خواهد.

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/course/models/course_models.dart';

void main() {
  group('Course — پوشش اشتراک از سرور', () {
    test('subscription_covered=true با قیمت واقعی: پوشش نمایش داده می‌شود', () {
      final c = Course.fromJson(const {
        'id': 7,
        'title': 'دورهٔ پوشش‌دار',
        'slug': 'cov-1',
        'price': '700000',
        'is_free': false,
        'subscription_covered': true,
      });

      expect(c.subscriptionCovered, isTrue);
      expect(c.showsSubscriptionCoverage, isTrue);
      expect(c.priceLabel, '۷۰۰۰۰۰ تومان');
    });

    test('رایگان با پوشش: برچسب لازم نیست', () {
      final c = Course.fromJson(const {
        'id': 8,
        'title': 'دورهٔ رایگان',
        'slug': 'cov-2',
        'price': '0',
        'is_free': true,
        'subscription_covered': true,
      });

      expect(c.showsSubscriptionCoverage, isFalse);
      expect(c.priceLabel, 'رایگان');
    });

    test('بدون فیلد در پاسخ (سرور قدیمی): پوشش ندارد', () {
      final c = Course.fromJson(const {
        'id': 9,
        'title': 'بدون فیلد',
        'slug': 'cov-3',
        'price': '120000',
      });

      expect(c.subscriptionCovered, isFalse);
      expect(c.showsSubscriptionCoverage, isFalse);
    });

    test('پوشش قیمت را صفر نمی‌کند — سبد مبلغ نهایی را از Preview می‌گیرد', () {
      final c = Course.fromJson(const {
        'id': 10,
        'title': 'پوشش‌دار',
        'slug': 'cov-4',
        'price': '250000',
        'is_free': false,
        'subscription_covered': true,
      });

      expect(c.priceInt, 250000);
    });
  });
}
