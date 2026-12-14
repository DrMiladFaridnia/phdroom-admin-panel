// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_today_sessions.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_widgets.dart';

class _Session {
  const _Session({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.status,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String time;
  final String status;
  final Color color;
}

const List<_Session> _sessions = [
  _Session(
    title: 'جلسه آشنایی سارا محمدی',
    subtitle: 'با علی احمدی — حضوری',
    time: '۱۰:۳۰',
    status: 'برگزار شد',
    color: MobileConsultantColors.green,
  ),
  _Session(
    title: 'بررسی مدارک مریم کاظمی',
    subtitle: 'پیگیری پرونده معرفی',
    time: '۱۲:۰۰',
    status: 'در انتظار',
    color: MobileConsultantColors.orange,
  ),
  _Session(
    title: 'مشاوره نازنین قربانی',
    subtitle: 'با حسین کریمی — آنلاین',
    time: '۱۴:۰۰',
    status: 'برنامه‌ریزی شده',
    color: MobileConsultantColors.blue,
  ),
];

class MobileTodaySessions extends StatelessWidget {
  const MobileTodaySessions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MobileSectionHeader(
          title: 'برنامه جلسات امروز',
          linkLabel: 'مشاهده همه',
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: MobileConsultantColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MobileConsultantColors.border, width: 1),
            boxShadow: const [MobileConsultantColors.softShadow],
          ),
          child: Column(
            children: [
              for (var i = 0; i < _sessions.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
                  child: _SessionRow(session: _sessions[i]),
                ),
                if (i != _sessions.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: MobileConsultantColors.border,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final _Session session;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MobileConsultantText.bodyStrong(13.5),
              ),
              const SizedBox(height: 4),
              Text(
                session.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MobileConsultantText.body(11.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: session.color,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  MobileConsultantText.fa(session.time),
                  style: const TextStyle(
                    fontFamily: MobileConsultantText.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MobileConsultantColors.navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: MobileConsultantColors.tint(session.color),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                session.status,
                style: MobileConsultantText.tag(
                  10.5,
                ).copyWith(color: session.color),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
