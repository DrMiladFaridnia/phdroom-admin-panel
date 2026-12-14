// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_kpi_row.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';

class _KpiItem {
  const _KpiItem({
    required this.title,
    required this.value,
    required this.delta,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String delta;
  final IconData icon;
  final Color color;
}

class KpiRow extends StatelessWidget {
  const KpiRow({super.key});

  static final List<_KpiItem> _items = [
    _KpiItem(
      title: 'جلسات این ماه',
      value: '۱۸',
      delta: '↑ ۲+ جلسه نسبت به ماه قبل',
      icon: IconsaxPlusLinear.calendar_1,
      color: MatchmakingDashboardColors.red,
    ),
    _KpiItem(
      title: 'نرخ موفقیت',
      value: '۴۳.۷٪',
      delta: '↑ ۶٪ نسبت به ماه قبل',
      icon: IconsaxPlusLinear.star,
      color: MatchmakingDashboardColors.orange,
    ),
    _KpiItem(
      title: 'معرفی‌های موفق',
      value: '۱۴',
      delta: '↑ ۳+ مورد نسبت به ماه قبل',
      icon: IconsaxPlusLinear.tick_circle,
      color: MatchmakingDashboardColors.blue,
    ),
    _KpiItem(
      title: 'معرفی‌های انجام شده',
      value: '۳۲',
      delta: '↑ ۵+ مورد نسبت به ماه قبل',
      icon: IconsaxPlusLinear.profile_2user,
      color: MatchmakingDashboardColors.purple,
    ),
    _KpiItem(
      title: 'مراجعان من',
      value: '۶۸',
      delta: '↑ ۸+ نفر نسبت به ماه قبل',
      icon: IconsaxPlusLinear.profile,
      color: MatchmakingDashboardColors.green,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1150
            ? 5
            : width >= 760
            ? 3
            : width >= 520
            ? 2
            : 1;
        Widget card(int index) => _KpiCard(item: _items[index]);
        final spacing = 18.0;

        if (columns == 5) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(
              _items.length,
              (i) => Expanded(
                flex: 1,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: i == _items.length - 1 ? 0 : spacing,
                  ),
                  child: card(i),
                ),
              ),
            ),
          );
        }

        final double itemWidth = (width - (columns - 1) * spacing) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List.generate(
            _items.length,
            (i) => SizedBox(width: itemWidth, child: card(i)),
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _KpiItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        color: MatchmakingDashboardColors.white,
        borderRadius: BorderRadius.circular(
          MatchmakingDashboardSpacing.cardRadius,
        ),
        border: Border.all(color: MatchmakingDashboardColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17213D).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: MatchmakingDashboardTextStyles.body(13.5)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  item.value.toPersianDigit(),
                  style: MatchmakingDashboardTextStyles.kpiValue(26),
                ),
              ),
              const SizedBox(width: 14),
              DashboardIconBadge(
                icon: item.icon,
                color: item.color,
                size: 22,
                boxSize: 46,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                IconsaxPlusLinear.trend_up,
                size: 17,
                color: MatchmakingDashboardColors.green,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.delta.toPersianDigit(),
                  style: const TextStyle(
                    fontFamily: MatchmakingDashboardTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: MatchmakingDashboardColors.green,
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
