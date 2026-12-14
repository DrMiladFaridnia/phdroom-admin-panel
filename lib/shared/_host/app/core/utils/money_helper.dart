// lib/app/core/utils/money_helper.dart
// Formatter مشترک پول (§68) — یکجا همه‌جا: «۲,۴۰۰,۰۰۰ تومان».

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

abstract final class MoneyHelper {
  MoneyHelper._();

  /// «2,400,000 تومان» با ارقام فارسی؛ صفر را «۰» برمی‌گرداند.
  static String toman(num? amount, {bool showUnit = true}) {
    final v = (amount ?? 0).round();
    final text = v.toPersianWithComma;
    return showUnit ? '$text تومان' : text;
  }

  /// با پیشوند اختیاری: «مانده: ۱۲۰,۰۰۰ تومان»
  static String labeled(String label, num? amount) =>
      '$label ${toman(amount)}';

  /// «۱۲۳٬۴۵۶» / «123,456» → 123456 — برای فیلدهای مبلغی که کاربر تایپ می‌کند.
  static int amountFromText(String raw) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final faRunes = fa.runes.toList();
    final arRunes = ar.runes.toList();
    final digits = StringBuffer();
    for (final c in raw.runes) {
      if (c >= 48 && c <= 57) {
        digits.writeCharCode(c);
        continue;
      }
      final i = faRunes.indexOf(c);
      if (i >= 0) {
        digits.writeCharCode(48 + i);
        continue;
      }
      final j = arRunes.indexOf(c);
      if (j >= 0) digits.writeCharCode(48 + j);
    }
    return int.tryParse(digits.toString()) ?? 0;
  }
}

extension MoneyFormatExt on num {
  String get toToman => MoneyHelper.toman(this);
}
