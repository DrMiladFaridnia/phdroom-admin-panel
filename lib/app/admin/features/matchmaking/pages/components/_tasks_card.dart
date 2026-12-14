// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_tasks_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_filter_pill.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_status_badge.dart';

class TasksCard extends StatelessWidget {
  const TasksCard({super.key});

  @override
  Widget build(BuildContext context) {
    final tasks = MatchmakingDashboardSampleData.tasks;
    return DashboardCard(
      title: 'وظایف و پیگیری‌ها',
      icon: IconsaxPlusLinear.clipboard_tick,
      iconColor: MatchmakingDashboardColors.blue,
      trailing: const DashboardFilterPill(
        label: MatchmakingDashboardSampleData.tasksFilter,
        options: ['۶ مورد اخیر', 'امروز', 'فردا', 'این هفته'],
      ),
      footer: const DashboardSeeMoreLink(label: 'مشاهده همه وظایف'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            _TaskRow(data: tasks[i] as Map<String, dynamic>),
            if (i != tasks.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: MatchmakingDashboardColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TaskCheckbox(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['title'] as String,
                  style: MatchmakingDashboardTextStyles.bodyStrong(13),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      IconsaxPlusLinear.clock,
                      size: 13,
                      color: MatchmakingDashboardColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      MatchmakingDashboardTextStyles.fa(data['time']),
                      style: MatchmakingDashboardTextStyles.body(12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: DashboardStatusBadge(
              label: data['status'] as String,
              type: taskBadgeType(data['type'] as String),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCheckbox extends StatefulWidget {
  const _TaskCheckbox();

  @override
  State<_TaskCheckbox> createState() => _TaskCheckboxState();
}

class _TaskCheckboxState extends State<_TaskCheckbox> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => setState(() => _checked = !_checked),
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: _checked
              ? MatchmakingDashboardColors.green
              : MatchmakingDashboardColors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: _checked
                ? MatchmakingDashboardColors.green
                : MatchmakingDashboardColors.border,
            width: 1.5,
          ),
        ),
        child: _checked
            ? const Icon(
                IconsaxPlusLinear.tick_circle,
                size: 14,
                color: MatchmakingDashboardColors.white,
              )
            : null,
      ),
    );
  }
}
