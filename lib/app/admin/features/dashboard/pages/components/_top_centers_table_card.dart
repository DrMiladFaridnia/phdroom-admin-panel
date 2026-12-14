// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_top_centers_table_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_filter_pill.dart';

/// کارت جدول «عملکرد مراکز برتر»
class AdminMetricsTopCentersTableCard extends StatefulWidget {
  const AdminMetricsTopCentersTableCard({super.key});

  @override
  State<AdminMetricsTopCentersTableCard> createState() =>
      _AdminMetricsTopCentersTableCardState();
}

class _AdminMetricsTopCentersTableCardState
    extends State<AdminMetricsTopCentersTableCard> {
  int _hoveredIndex = -1;

  @override
  Widget build(BuildContext context) {
    final rows = AdminMetricsSampleData.topCenters;

    return AdminMetricsCard(
      title: 'عملکرد مراکز برتر',
      trailing: const AdminMetricsFilterPill(
        label: '۳۰ روز اخیر',
        options: ['۳۰ روز اخیر', '۷ روز اخیر', 'سال اخیر'],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // هدر جدول
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: AdminMetricsColors.tableHeaderBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const _TableHeaderRow(),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                thickness: 1,
                color: AdminMetricsColors.border,
              ),
              itemBuilder: (context, index) {
                return MouseRegion(
                  onEnter: (_) => setState(() => _hoveredIndex = index),
                  onExit: (_) => setState(() => _hoveredIndex = -1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    color: _hoveredIndex == index
                        ? const Color(0xFFF6F8FC)
                        : Colors.transparent,
                    child: _TableRow(index: index),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: AdminMetricsSeeMoreLink(label: 'مشاهده همه مراکز'),
          ),
        ],
      ),
    );
  }
}

class _TableHeaderRow extends StatelessWidget {
  const _TableHeaderRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(flex: 5, child: _Cell('ردیف', style: null)),
        Expanded(flex: 26, child: _Cell('نام مرکز', style: null)),
        Expanded(flex: 15, child: _Cell('تعداد کاربران', style: null)),
        Expanded(flex: 12, child: _Cell('معرفیها', style: null)),
        Expanded(flex: 12, child: _Cell('موفقیتها', style: null)),
        Expanded(flex: 12, child: _Cell('نرخ موفقیت', style: null)),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final effective =
        style ??
        const TextStyle(
          fontFamily: AdminMetricsTextStyles.fontFamily,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AdminMetricsColors.textSecondary,
        );
    return Text(text, style: effective);
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final row = AdminMetricsSampleData.topCenters[index];
    final biggest = index == 0;

    const titleStyle = TextStyle(
      fontFamily: AdminMetricsTextStyles.fontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: AdminMetricsColors.textPrimary,
    );
    const valueStyle = TextStyle(
      fontFamily: AdminMetricsTextStyles.fontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: AdminMetricsColors.textPrimary,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      child: Row(
        children: [
          // ردیف
          Expanded(
            flex: 5,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (biggest)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(end: 6),
                    child: Icon(
                      IconsaxPlusBold.star,
                      size: 13,
                      color: Color(0xFFF5B83B),
                    ),
                  ),
                Text(AdminMetricsTextStyles.fa(index + 1), style: titleStyle),
              ],
            ),
          ),
          // نام مرکز
          Expanded(
            flex: 26,
            child: Text(
              row['name'] as String,
              style: titleStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // کاربران
          Expanded(flex: 15, child: _Value(row['users'] as String)),
          // معرفیها
          Expanded(flex: 12, child: _Value(row['referrals'] as String)),
          // موفقیتها
          Expanded(flex: 12, child: _Value(row['successes'] as String)),
          // نرخ موفقیت
          Expanded(
            flex: 12,
            child: Text(
              row['rate'] as String,
              style: valueStyle,
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AdminMetricsTextStyles.fontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AdminMetricsColors.textPrimary,
      ),
    );
  }
}
