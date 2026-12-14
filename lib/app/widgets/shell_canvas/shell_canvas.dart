// بک‌گراند مشترک شل — خاکستری روشن برای همهٔ صفحات داخل شل.
// بدون وابستگی به DashboardProvider تا روی همهٔ صفحات داخل شل کار کند.

import 'package:flutter/material.dart';

class ShellCanvas extends StatelessWidget {
  const ShellCanvas({super.key, required this.child});

  final Widget child;

  /// رنگ بوم داشبورد — خاکستری روشن (جدا از هدر سفید)
  static const Color canvas = Color(0xFFF2F3F5);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? Theme.of(context).scaffoldBackgroundColor
        : canvas;

    return ColoredBox(
      color: base,
      child: child,
    );
  }
}
