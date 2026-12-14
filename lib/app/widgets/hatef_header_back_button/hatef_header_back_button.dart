// دکمهٔ بازگشت هدر — فلش نازک با نوک به راست (RTL فارسی).
// مشترک مشتری و ادمین؛ بدون وابستگی به جهت متن آیکن برنمی‌گردد.
// مرجع بصری: فلش «لیست‌های من» (Digikala-style) — بدون دایره، نه chevron.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

/// فلش بازگشت هدر — عین مرجع «لیست‌های من».
class HatefHeaderBackButton extends StatelessWidget {
  const HatefHeaderBackButton({
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final String? tooltip;

  static const double _hit = 40;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final Color stroke = context.onSurface.withValues(alpha: 0.85);
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: _hit, height: _hit),
      // LTR اجباری: بعضی IconData در RTL برعکس می‌شوند و نوک به چپ
      // می‌افتد؛ کاربر نوک به راست می‌خواهد (مرجع لیست‌ها).
      icon: Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(
          Icons.arrow_forward,
          size: _iconSize,
          color: stroke,
        ),
      ),
    );
  }
}
