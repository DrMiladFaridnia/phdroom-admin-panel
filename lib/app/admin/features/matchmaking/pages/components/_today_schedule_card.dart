// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_today_schedule_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';

class TodayScheduleCard extends StatelessWidget {
  const TodayScheduleCard({super.key});

  @override
  Widget build(BuildContext context) {
    final meetings = MatchmakingDashboardSampleData.todayMeetings;
    return DashboardCard(
      title: 'برنامه جلسات امروز',
      icon: IconsaxPlusLinear.calendar_tick,
      iconColor: MatchmakingDashboardColors.green,
      footer: const DashboardSeeMoreLink(label: 'مشاهده همه جلسات'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < meetings.length; i++) ...[
            _MeetingItem(data: meetings[i] as Map<String, dynamic>),
            if (i != meetings.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _MeetingItem extends StatelessWidget {
  const _MeetingItem({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final isOnline = data['kind'] == 'online';
    final accent = isOnline
        ? MatchmakingDashboardColors.purple
        : MatchmakingDashboardColors.green;
    final typeIcon = isOnline
        ? IconsaxPlusLinear.video
        : IconsaxPlusLinear.profile_2user;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MatchmakingDashboardColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MatchmakingDashboardColors.border, width: 1),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MatchmakingDashboardTextStyles.fa(data['time']),
                style: MatchmakingDashboardTextStyles.bodyStrong(15),
              ),
              const SizedBox(height: 3),
              const Text(
                'امروز',
                style: TextStyle(
                  fontFamily: MatchmakingDashboardTextStyles.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: MatchmakingDashboardColors.textSecondary,
                ),
              ),
            ],
          ),
          Container(
            width: 1,
            height: 34,
            margin: const EdgeInsetsDirectional.symmetric(horizontal: 14),
            color: MatchmakingDashboardColors.border,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['title'] as String,
                  style: MatchmakingDashboardTextStyles.bodyStrong(13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(typeIcon, size: 14, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      data['type'] as String,
                      style: TextStyle(
                        fontFamily: MatchmakingDashboardTextStyles.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
