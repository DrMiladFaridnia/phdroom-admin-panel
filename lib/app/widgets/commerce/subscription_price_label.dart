// lib/app/widgets/commerce/subscription_price_label.dart
//
// برچسب قیمت پوشش‌داده‌شده با اشتراک (§«فقط قیمت رو نشونش بدی ولی حساب نشه»):
// مبلغ اصلی خط‌خورده می‌ماند و کنارش «با اشتراک شما» می‌آید. پوشش از سرور
// (زنجیرهٔ متقاضی ← مرکز ← منطقه) می‌آید، نه محاسبهٔ محلی.

import 'package:flutter/material.dart';

class SubscriptionPriceLabel extends StatelessWidget {
  const SubscriptionPriceLabel({
    super.key,
    required this.priceLabel,
    required this.covered,
    required this.priceStyle,
    required this.coveredStyle,
    this.struckColor,
  });

  final String priceLabel;
  final bool covered;
  final TextStyle priceStyle;
  final TextStyle coveredStyle;
  final Color? struckColor;

  @override
  Widget build(BuildContext context) {
    if (!covered) {
      return Text(
        priceLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: priceStyle,
      );
    }
    final struck = struckColor ?? priceStyle.color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            priceLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: priceStyle.copyWith(
              color: struck,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.lineThrough,
              decorationColor: struck,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('با اشتراک شما', maxLines: 1, style: coveredStyle),
      ],
    );
  }
}
