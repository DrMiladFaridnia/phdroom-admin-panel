// test/customer_back_history_test.dart
//
// منطق تاریخچه‌ی مکان‌نمای مشتری: دکمه‌بازگشت هدر باید «صفحه‌ی قبلی که کاربر
// در آن بوده» را بدهد حتی وقتی ناوبری با context.go بوده (استک روتر پاک).

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';

void main() {
  setUp(() => CustomerBackHistory.instance.reset());

  test('goهای پیاپی مثل مرورگر ثبت می‌شوند و previous صفحه‌ی قبل را می‌دهد', () {
    final h = CustomerBackHistory.instance;
    h.record('/customer-dashboard/smart-home');
    h.record('/customer-dashboard/courses');
    h.record('/customer-dashboard/blog');

    expect(h.previous('/customer-dashboard/blog'),
        '/customer-dashboard/courses');
    expect(h.previous('/customer-dashboard/courses'),
        '/customer-dashboard/smart-home');
    expect(h.previous('/customer-dashboard/smart-home'), isNull);
  });

  test('مسیر تکراری پشتِ هم دوباره push نمی‌شود', () {
    final h = CustomerBackHistory.instance;
    h.record('/a');
    h.record('/a');
    expect(h.previous('/a'), isNull);
  });

  test('برگشت واقعی (رفرش روی مسیر قبلی) سرِ استک را می‌چیند', () {
    final h = CustomerBackHistory.instance;
    h.record('/a');
    h.record('/b');
    h.record('/c');
    // کاربر با pop/go به b برمی‌گردد؛ حالا previousِ b باید a باشد نه c
    h.record('/b');
    expect(h.previous('/b'), '/a');
  });

  test('سقف استک از حد مجاز بلندتر نمی‌شود', () {
    final h = CustomerBackHistory.instance;
    for (var i = 0; i < 40; i++) {
      h.record('/p$i');
    }
    expect(h.previous('/p39'), '/p38');
  });
}
