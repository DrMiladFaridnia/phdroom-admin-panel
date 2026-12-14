// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_dashboard_fill_grid.dart
//
// گریدِ «پرکن» کاشی‌های داشبورد: تعداد کمتر از سقف ⇒ همان تعداد ستون، تا
// هیچ خانهٔ خالی وسط یا آخر ردیف نماند. ردیف آخر هم بین آیتم‌های موجودش
// پخش می‌شود، پس باکس همیشه پر دیده می‌شود (خواستهٔ کاربر برای دسترسی سریع
// و کارت‌های KPI، هم کاستومر و هم ادمین).

import 'package:flutter/material.dart';

class DashboardFillGrid extends StatelessWidget {
  const DashboardFillGrid({
    super.key,
    required this.itemCount,
    required this.maxColumns,
    required this.itemBuilder,
    this.spacing = 14,
    this.itemHeight,
  });

  final int itemCount;

  /// سقفِ ستون در این عرض؛ تعداد کمترِ آیتم‌ها این سقف را پایین می‌آورد.
  final int maxColumns;
  final Widget Function(int index) itemBuilder;

  final double spacing;

  /// ارتفاع ثابت هر کاشی؛ null یعنی ردیف به بلندترین آیتمِ خودش می‌رسد.
  final double? itemHeight;

  /// ستون‌ها با کمترین تعداد ردیف متعادل می‌شوند: ۶ آیتم و سقف ۵ ⇒ دو
  /// ردیفِ ۳تایی، نه ۵+۱.
  int get _columns {
    if (itemCount <= 0) return 1;
    final capped = maxColumns.clamp(1, itemCount);
    final rows = (itemCount / capped).ceil();
    return (itemCount / rows).ceil();
  }

  @override
  Widget build(BuildContext context) {
    if (itemCount <= 0) return const SizedBox.shrink();
    final columns = _columns;
    final rows = (itemCount / columns).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row < rows; row++) ...[
          if (row > 0) SizedBox(height: spacing),
          _buildRow(row, columns),
        ],
      ],
    );
  }

  Widget _buildRow(int row, int columns) {
    final start = row * columns;
    final end = (start + columns).clamp(0, itemCount);
    final children = <Widget>[];
    for (var i = start; i < end; i++) {
      if (i > start) children.add(SizedBox(width: spacing));
      children.add(Expanded(child: itemBuilder(i)));
    }
    final rowWidget = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (itemHeight case final height?) {
      return SizedBox(height: height, child: rowWidget);
    }
    return IntrinsicHeight(child: rowWidget);
  }
}
