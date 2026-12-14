// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_today_sessions.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';

/// کارت «جلسات امروز» — سه جلسه + لینک مشاهده همه
class MobileTodaySessions extends StatelessWidget {
  const MobileTodaySessions({super.key});

  @override
  Widget build(BuildContext context) {
    final sessions = _sessions(context);
    return MobileAdvisorCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                IconsaxPlusLinear.calendar_1,
                size: 16,
                color: MobileAdvisorColors.textPrimary(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'جلسات امروز',
                  style: MobileAdvisorTextStyles.bodyStrong(context, 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < sessions.length; i++) ...[
            _SessionRow(session: sessions[i]),
            if (i != sessions.length - 1) const SizedBox(height: 12),
          ],
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Icon(
                IconsaxPlusLinear.arrow_left,
                size: 16,
                color: MobileAdvisorColors.blue(context),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'مشاهده همه جلسات',
                    style: MobileAdvisorTextStyles.link(context),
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

class _SessionItem {
  const _SessionItem({
    required this.time,
    required this.title,
    required this.sub,
    required this.status,
    required this.color,
  });

  final String time;
  final String title;
  final String sub;
  final String status;
  final Color color;
}

List<_SessionItem> _sessions(BuildContext context) => [
  _SessionItem(
    time: '۱۰:۰۰',
    title: 'جلسه با سارا محمدی',
    sub: 'با امیر محمدی و نرگس احمدی',
    status: 'برگزار شد',
    color: MobileAdvisorColors.green(context),
  ),
  _SessionItem(
    time: '۱۲:۰۰',
    title: 'جلسه نگار رضایی',
    sub: 'با علی رضایی و فاطمه کریمی',
    status: 'در انتظار',
    color: MobileAdvisorColors.orange(context),
  ),
  _SessionItem(
    time: '۱۴:۰۰',
    title: 'جلسه محمد احمدی',
    sub: 'با حسین موسوی و مریم نادری',
    status: 'برنامه‌ریزی شده',
    color: MobileAdvisorColors.blue(context),
  ),
];

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final _SessionItem session;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // زمان
        SizedBox(
          width: 38,
          child: Text(
            session.time,
            style: MobileAdvisorTextStyles.bodyStrong(context, 11.5),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MobileAdvisorTextStyles.bodyStrong(context, 11.5),
              ),
              const SizedBox(height: 3),
              Text(
                session.sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MobileAdvisorTextStyles.body(context, 10.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 6,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: MobileAdvisorColors.soft(context, session.color),
              borderRadius: BorderRadius.circular(7),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                session.status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: MobileAdvisorTextStyles.fontFamily,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: session.color,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
