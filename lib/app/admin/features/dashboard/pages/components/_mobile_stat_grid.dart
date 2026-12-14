// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_stat_grid.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_widgets.dart';

class _StatData {
  const _StatData({
    required this.title,
    required this.value,
    required this.note,
    required this.noteNum,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String note;
  final String noteNum;
  final IconData icon;
  final Color color;
}

const List<_StatData> _stats = [
  _StatData(
    title: 'پروژه‌های من',
    value: '۱۲',
    note: 'پروژه فعال',
    noteNum: '۸',
    icon: IconsaxPlusLinear.folder,
    color: MobileConsultantColors.blue,
  ),
  _StatData(
    title: 'معرفی‌های انجام شده',
    value: '۳۲',
    note: 'معرفی جدید',
    noteNum: '۵',
    icon: IconsaxPlusLinear.profile_tick,
    color: MobileConsultantColors.green,
  ),
  _StatData(
    title: 'جلسات این ماه',
    value: '۱۸',
    note: 'نسبت به ماه قبل',
    noteNum: '+۲',
    icon: IconsaxPlusLinear.calendar_1,
    color: MobileConsultantColors.purple,
  ),
  _StatData(
    title: 'نرخ موفقیت معرفی‌ها',
    value: '۴۳٪',
    note: 'رشد در این ماه',
    noteNum: '+۶٪',
    icon: IconsaxPlusLinear.heart_tick,
    color: MobileConsultantColors.orange,
  ),
];

class MobileStatGrid extends StatelessWidget {
  const MobileStatGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard(data: _stats[0])),
            const SizedBox(width: 12),
            Expanded(child: _StatCard(data: _stats[1])),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard(data: _stats[2])),
            const SizedBox(width: 12),
            Expanded(child: _StatCard(data: _stats[3])),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: MobileConsultantColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MobileConsultantColors.tint(data.color, alpha: 0.35),
        ),
        boxShadow: const [MobileConsultantColors.softShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.title, style: MobileConsultantText.body(12)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  MobileConsultantText.fa(data.value),
                  style: MobileConsultantText.kpi(24),
                ),
              ),
              const SizedBox(width: 10),
              MobileCircleIcon(
                icon: data.icon,
                color: data.color,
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
                  text: MobileConsultantText.fa(data.noteNum),
                  style: const TextStyle(
                    fontFamily: MobileConsultantText.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MobileConsultantColors.green,
                  ),
                ),
                TextSpan(
                  text: '  ${data.note}',
                  style: const TextStyle(
                    fontFamily: MobileConsultantText.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: MobileConsultantColors.secondary,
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
