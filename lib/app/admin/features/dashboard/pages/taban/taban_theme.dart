// پالت و ابزارهای مشترک داشبورد مدیریت تابان.

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

abstract final class TabanTheme {
  static const font = 'Vazirmatn';

  static const pageBg = Color(0xFFEEF3F1);
  static const primary = Color(0xFF1F9D6B);
  static const deep = Color(0xFF0F6B4C);
  static const mint = Color(0xFF8FD9B6);
  static const blue = Color(0xFF3B82F6);
  static const purple = Color(0xFF7C5CE6);
  static const orange = Color(0xFFE0952B);
  static const red = Color(0xFFE5534B);
  static const yellow = Color(0xFFFFF6DB);
  static const text = Color(0xFF1F2A2E);
  static const muted = Color(0xFF7A8A8F);
  static const border = Color(0xFFE6ECEA);
  static const card = Color(0xFFFFFFFF);

  static const radius = 16.0;
  static const pagePad = 24.0;
  static const cardGap = 16.0;
  static const sectionGap = 40.0;

  static const cardShadow = [
    BoxShadow(color: Color(0x0F0F3C2D), blurRadius: 20, offset: Offset(0, 6)),
  ];

  static const wideBp = 1280.0;
  static const midBp = 900.0;

  static TextStyle ts(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
  }) {
    return TextStyle(
      fontFamily: font,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static Color series(int index) {
    const colors = [primary, blue, purple, orange, deep, red];
    return colors[index % colors.length];
  }

  static Color category(String name) {
    if (name.contains('زوج')) return purple;
    if (name.contains('کودک')) return orange;
    if (name.contains('کارگاه')) return blue;
    if (name.contains('خانواد')) return deep;
    if (name.contains('آنلاین')) return blue;
    if (name.contains('فرد')) return primary;
    return primary;
  }
}

/// رقم‌های انگلیسی را به فارسی برمی‌گرداند.
String faDigits(String input) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  final buf = StringBuffer();
  for (final ch in input.split('')) {
    final i = en.indexOf(ch);
    buf.write(i >= 0 ? fa[i] : ch);
  }
  return buf.toString();
}

String faNum(num value) => faDigits(value.round().toString());

String faFixed(num value, int fraction) =>
    faDigits(value.toStringAsFixed(fraction));

String faSigned(num value, {String suffix = ''}) {
  final rounded = value is int ? value : value.round();
  final sign = rounded > 0 ? '+' : '';
  return faDigits('$sign$rounded$suffix');
}

String faGrouped(num value) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('٬');
    buf.write(digits[i]);
  }
  final core = faDigits(buf.toString());
  return negative ? '-$core' : core;
}

/// هستهٔ میلیون تومان: 241500000 → ۲۴۱٫۵
String faMillionsCore(num toman) {
  final millions = toman / 1000000;
  final rounded = (millions * 10).round() / 10;
  final negative = rounded < 0;
  final abs = negative ? -rounded : rounded;
  final text = (abs - abs.round()).abs() < 0.001
      ? abs.round().toString()
      : abs.toStringAsFixed(1);
  final core = faDigits(text.replaceAll('.', '٫'));
  return negative ? '-$core' : core;
}

String faMoneyMillions(num toman) => '${faMillionsCore(toman)} م تومان';

String faMoney(num toman) {
  final abs = toman.abs();
  if (abs >= 1000000 || abs == 0) return faMoneyMillions(toman);
  if (abs >= 1000) {
    final thousands = abs / 1000;
    final rounded = (thousands * 10).round() / 10;
    final text = (rounded - rounded.round()).abs() < 0.001
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1);
    final core = faDigits(text.replaceAll('.', '٫'));
    final signed = toman < 0 ? '-$core' : core;
    return '$signed هزار تومان';
  }
  return '${faGrouped(toman)} تومان';
}

String faJalaliDate(DateTime dt) {
  final j = Jalali.fromDateTime(dt.toLocal());
  final m = j.month.toString().padLeft(2, '0');
  final d = j.day.toString().padLeft(2, '0');
  return faDigits('${j.year}/$m/$d');
}

String faWhen(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final dt = DateTime.tryParse(raw.trim());
  if (dt == null) return faDigits(raw);
  final local = dt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${faJalaliDate(local)} · ${faDigits('$hh:$mm')}';
}

String faDayLabel(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final dt = DateTime.tryParse(raw.trim());
  if (dt == null) return faDigits(raw);
  return faJalaliDate(dt);
}

String tabanIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String tabanIsoMonth(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  return '$y-$m';
}

class TabanBackdrop extends StatelessWidget {
  const TabanBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: TabanTheme.pageBg,
      child: Stack(
        children: [
          const Positioned(
            top: -160,
            right: -80,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x738FD9B6), Color(0x008FD9B6)],
                  ),
                ),
                child: SizedBox(width: 460, height: 460),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class TabanRefreshBar extends StatelessWidget {
  const TabanRefreshBar({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: active
          ? const LinearProgressIndicator(
              minHeight: 2,
              color: TabanTheme.primary,
              backgroundColor: TabanTheme.border,
            )
          : const SizedBox.shrink(),
    );
  }
}

class TabanLegendItem {
  const TabanLegendItem(this.color, this.label);

  final Color color;
  final String label;
}

class TabanLegend extends StatelessWidget {
  const TabanLegend({super.key, required this.items});

  final List<TabanLegendItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                item.label,
                style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.muted),
              ),
            ],
          ),
      ],
    );
  }
}

class TabanSplit extends StatelessWidget {
  const TabanSplit({
    super.key,
    required this.spans,
    required this.children,
    this.gap = TabanTheme.cardGap,
  });

  final List<int> spans;
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    assert(spans.length == children.length);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (children.isEmpty) return const SizedBox.shrink();
        if (w < TabanTheme.midBp || children.length == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _vSeparated(children, gap),
          );
        }
        if (w < TabanTheme.wideBp) {
          final rows = <Widget>[];
          for (var i = 0; i < children.length; i += 2) {
            if (i + 1 >= children.length) {
              rows.add(children[i]);
            } else {
              rows.add(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: children[i]),
                    SizedBox(width: gap),
                    Expanded(child: children[i + 1]),
                  ],
                ),
              );
            }
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _vSeparated(rows, gap),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(flex: spans[i] <= 0 ? 1 : spans[i], child: children[i]),
            ],
          ],
        );
      },
    );
  }
}

class TabanGrid extends StatelessWidget {
  const TabanGrid({
    super.key,
    required this.children,
    this.wide = 3,
    this.mid = 2,
    this.narrow = 1,
    this.gap = TabanTheme.cardGap,
  });

  final List<Widget> children;
  final int wide;
  final int mid;
  final int narrow;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (children.isEmpty) return const SizedBox.shrink();
        final w = constraints.maxWidth;
        final wanted = w >= TabanTheme.wideBp
            ? wide
            : w >= TabanTheme.midBp
            ? mid
            : narrow;
        final cols = wanted.clamp(1, children.length);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i += cols) ...[
              if (i > 0) SizedBox(height: gap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < cols; j++) ...[
                    if (j > 0) SizedBox(width: gap),
                    Expanded(
                      child: i + j < children.length
                          ? children[i + j]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

List<Widget> _vSeparated(List<Widget> items, double gap) {
  return [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) SizedBox(height: gap),
      items[i],
    ],
  ];
}
