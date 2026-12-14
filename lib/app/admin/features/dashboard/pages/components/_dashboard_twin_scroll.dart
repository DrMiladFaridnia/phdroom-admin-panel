// کاروسل موبایل: هر صفحه دو کارت زیر هم، اسکرول افقی به چپ/راست (سبک اسنپ‌فود).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_fill_grid.dart';

class DashboardTwinScroll extends StatelessWidget {
  const DashboardTwinScroll({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.itemHeight = 148,
    this.gap = 12,
    this.breakpoint = 760,
    this.maxColumnsDesktop = 5,
  });

  final int itemCount;
  final Widget Function(int index) itemBuilder;
  final double itemHeight;
  final double gap;
  final double breakpoint;
  final int maxColumnsDesktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= breakpoint) {
          final maxColumns = c.maxWidth >= 1100
              ? maxColumnsDesktop
              : c.maxWidth >= 900
                  ? 3
                  : 2;
          return DashboardFillGrid(
            itemCount: itemCount,
            maxColumns: maxColumns,
            itemHeight: itemHeight,
            spacing: gap,
            itemBuilder: itemBuilder,
          );
        }

        // موبایل: صفحات افقی؛ هر صفحه دو کارت زیر هم.
        final pages = (itemCount / 2).ceil();
        final pageWidth = c.maxWidth;
        return SizedBox(
          height: itemHeight * 2 + gap + 8,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: pages,
            separatorBuilder: (_, __) => SizedBox(width: gap),
            itemBuilder: (context, page) {
              final a = page * 2;
              final b = a + 1;
              return SizedBox(
                width: pageWidth * 0.92,
                child: Column(
                  children: [
                    SizedBox(
                      height: itemHeight,
                      width: double.infinity,
                      child: itemBuilder(a),
                    ),
                    SizedBox(height: gap),
                    if (b < itemCount)
                      SizedBox(
                        height: itemHeight,
                        width: double.infinity,
                        child: itemBuilder(b),
                      )
                    else
                      SizedBox(height: itemHeight),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
