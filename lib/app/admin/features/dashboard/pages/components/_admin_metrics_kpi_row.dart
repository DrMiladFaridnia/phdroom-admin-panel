// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_admin_metrics_kpi_row.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';

class AdminMetricsKpiRow extends StatelessWidget {
  const AdminMetricsKpiRow({super.key});

  static const List<IconData> _icons = [
    IconsaxPlusLinear.heart,
    IconsaxPlusLinear.people,
    IconsaxPlusLinear.profile,
    IconsaxPlusLinear.profile_2user,
    IconsaxPlusLinear.buildings,
  ];

  static const List<Color> _colors = [
    AdminMetricsColors.green,
    AdminMetricsColors.orange,
    AdminMetricsColors.purple,
    AdminMetricsColors.blue,
    AdminMetricsColors.green,
  ];

  @override
  Widget build(BuildContext context) {
    final items = AdminMetricsSampleData.kpis;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 640) {
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (var i = 0; i < items.length; i++)
                SizedBox(
                  width: width >= 320 ? (width - 16) / 2 : width,
                  child: _KpiCard(
                    item: items[i],
                    icon: _icons[i],
                    color: _colors[i],
                  ),
                ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: i == items.length - 1 ? 0 : AdminMetricsSpacing.gap,
                  ),
                  child: _KpiCard(
                    item: items[i],
                    icon: _icons[i],
                    color: _colors[i],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item, required this.icon, required this.color});

  final Map<String, dynamic> item;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AdminMetricsSpacing.kpiHeight,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: AdminMetricsColors.white,
        borderRadius: BorderRadius.circular(AdminMetricsSpacing.cardRadius),
        border: Border.all(color: AdminMetricsColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14213D).withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ردیف: عنوان (راست) + آیکون (چپ)
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item['title'] as String,
                    maxLines: 1,
                    softWrap: false,
                    style: AdminMetricsTextStyles.body(13.5),
                  ),
                ),
              ),
              AdminMetricsIconBadge(
                icon: icon,
                color: color,
                boxSize: 40,
                iconSize: 17,
              ),
            ],
          ),
          const Spacer(),
          // عدد بزرگ
          Text(
            item['value'] as String,
            style: AdminMetricsTextStyles.kpiValue(),
          ),
          const SizedBox(height: 12),
          // رشد نسبت به ماه قبل
          Row(
            children: [
              const Icon(
                IconsaxPlusLinear.arrow_up,
                size: 16,
                color: AdminMetricsColors.green,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${item['growth']} نسبت به ماه قبل',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AdminMetricsTextStyles.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AdminMetricsColors.green,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
