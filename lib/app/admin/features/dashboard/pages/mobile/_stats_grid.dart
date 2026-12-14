// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_stats_grid.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';

/// چهار کارت آماری (۲×۲) — استایل منطبق بر داشبورد مشاور مرجع
class MobileStatsGrid extends StatelessWidget {
  const MobileStatsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard(item: items[0])),
            const SizedBox(width: MobileAdvisorSpacing.gap),
            Expanded(child: _StatCard(item: items[1])),
          ],
        ),
        const SizedBox(height: MobileAdvisorSpacing.gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard(item: items[2])),
            const SizedBox(width: MobileAdvisorSpacing.gap),
            Expanded(child: _StatCard(item: items[3])),
          ],
        ),
      ],
    );
  }
}

class _StatItem {
  const _StatItem({
    required this.title,
    required this.value,
    required this.noteNum,
    required this.note,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String noteNum;
  final String note;
  final IconData icon;
  final Color color;
}

List<_StatItem> _items(BuildContext context) => [
  _StatItem(
    title: 'پروژه‌های فعال',
    value: '۲٬۴۵۶',
    noteNum: '۸٪',
    note: 'نسبت به ماه قبل',
    icon: IconsaxPlusLinear.people,
    color: MobileAdvisorColors.blue(context),
  ),
  _StatItem(
    title: 'معرفی‌های امروز',
    value: '۲۸',
    noteNum: '۱۶٪',
    note: 'نسبت به دیروز',
    icon: IconsaxPlusLinear.profile_2user,
    color: MobileAdvisorColors.green(context),
  ),
  _StatItem(
    title: 'جلسات امروز',
    value: '۱۸',
    noteNum: '۳٪',
    note: 'نسبت به دیروز',
    icon: IconsaxPlusLinear.calendar_1,
    color: MobileAdvisorColors.purple(context),
  ),
  _StatItem(
    title: 'نرخ موفقیت',
    value: '۶۴.۲٪',
    noteNum: '۵٪',
    note: 'نسبت به ماه قبل',
    icon: IconsaxPlusLinear.heart_tick,
    color: MobileAdvisorColors.orange(context),
  ),
];

class _StatCard extends StatelessWidget {
  const _StatCard({required this.item});

  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MobileAdvisorColors.soft(context, item.color, alpha: 0.35),
        ),
        boxShadow: mobileAdvisorSoftShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            maxLines: 2,
            softWrap: true,
            style: MobileAdvisorTextStyles.cardTitle(context, 12),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item.value,
                    style: MobileAdvisorTextStyles.kpiValue(context, 24),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              MobileAdvisorIconCircle(
                icon: item.icon,
                color: item.color,
                size: 48,
                iconSize: 23,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '↑ ${item.noteNum}',
                  style: TextStyle(
                    fontFamily: MobileAdvisorTextStyles.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MobileAdvisorColors.green(context),
                  ),
                ),
                TextSpan(
                  text: '  ${item.note}',
                  style: TextStyle(
                    fontFamily: MobileAdvisorTextStyles.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: MobileAdvisorColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
