// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_alerts_section.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';

/// بخش «اعلان‌ها و هشدارها» — عنوان + کارت سفید با سه ردیف اعلان
class MobileAlertsSection extends StatelessWidget {
  const MobileAlertsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = _alerts(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              IconsaxPlusLinear.notification_1,
              size: 18,
              color: MobileAdvisorColors.textPrimary(context),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'اعلان‌ها و هشدارها',
                style: MobileAdvisorTextStyles.sectionTitle(context),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  IconsaxPlusLinear.arrow_left,
                  size: 16,
                  color: MobileAdvisorColors.blue(context),
                ),
                const SizedBox(width: 6),
                Text(
                  'مشاهده همه',
                  style: MobileAdvisorTextStyles.link(context),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        MobileAdvisorCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < alerts.length; i++) ...[
                _AlertRow(alert: alerts[i]),
                if (i != alerts.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: MobileAdvisorColors.divider(context),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertItem {
  const _AlertItem({required this.text, required this.dot, required this.time});

  final String text;
  final Color dot;
  final String time;
}

List<_AlertItem> _alerts(BuildContext context) => [
  _AlertItem(
    text: '۳ جلسه مشاوره در ۲۴ ساعت آینده دارید.',
    dot: MobileAdvisorColors.red(context),
    time: '۲ دقیقه پیش',
  ),
  _AlertItem(
    text: 'پروژه‌های نیازمند پیگیری: ۱۲ مورد',
    dot: MobileAdvisorColors.orange(context),
    time: '۴۵ دقیقه پیش',
  ),
  _AlertItem(
    text: 'گزارش ماهانه عملکرد مرکز آماده شده است.',
    dot: MobileAdvisorColors.blue(context),
    time: '۲ ساعت پیش',
  ),
];

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert});

  final _AlertItem alert;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 16, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // متن (راست) + نقطه رنگی
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: alert.dot,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    alert.text,
                    style: MobileAdvisorTextStyles.bodyStrong(context, 12.5),
                  ),
                ),
              ],
            ),
          ),
          // زمان (چپ)
          const SizedBox(width: 10),
          Text(alert.time, style: MobileAdvisorTextStyles.body(context, 11)),
        ],
      ),
    );
  }
}
