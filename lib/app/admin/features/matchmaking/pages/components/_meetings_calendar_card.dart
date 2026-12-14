// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_meetings_calendar_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';

const List<String> _weekDays = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

/// اردیبهشت ۱۴۰۵ = میلادی ۲۱ فروردین تا ... (نمونه)
const int _monthStartWeekdayOffset =
    3; // شنبه=0؛ اردیبهشت ۱۴۰۵ از سه‌شنبه شروع می‌شود
const int _daysInMonth = 31;

/// روزهای دارای جلسه (نمونه)
const Set<int> _meetingDays = {3, 7, 9, 12, 15, 18, 20, 22, 25, 27};
const int _highlightedDay = 22;

class MeetingsCalendarCard extends StatelessWidget {
  const MeetingsCalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'تقویم جلسات',
      subtitle: 'اردیبهشت ۱۴۰۵',
      icon: IconsaxPlusLinear.calendar_edit,
      iconColor: MatchmakingDashboardColors.purple,
      actions: [
        _RoundIconButton(icon: IconsaxPlusLinear.arrow_right),
        const SizedBox(width: 8),
        _RoundIconButton(icon: IconsaxPlusLinear.arrow_left),
      ],
      footer: const DashboardSeeMoreLink(label: 'مشاهده برنامه کامل'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          _buildWeekHeader(context),
          const SizedBox(height: 8),
          _buildMonthGrid(context),
        ],
      ),
    );
  }

  Widget _buildWeekHeader(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _weekDays.length; i++)
          Expanded(
            child: Center(
              child: Text(
                _weekDays[i],
                style: MatchmakingDashboardTextStyles.bodyStrong(12.5),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMonthGrid(BuildContext context) {
    final totalCells = 42;
    final List<int?> cells = List<int?>.filled(totalCells, null);
    for (var d = 1; d <= _daysInMonth; d++) {
      cells[_monthStartWeekdayOffset + d - 1] = d;
    }

    final rows = <Widget>[];
    for (var r = 0; r < totalCells ~/ 7; r++) {
      rows.add(
        Row(
          children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
                  child: _DayCell(
                    day: cells[r * 7 + c],
                    highlighted: cells[r * 7 + c] == _highlightedDay,
                    hasMeeting:
                        cells[r * 7 + c] != null &&
                        _meetingDays.contains(cells[r * 7 + c]) &&
                        cells[r * 7 + c] != _highlightedDay,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {},
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: MatchmakingDashboardColors.inputFill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 14,
          color: MatchmakingDashboardColors.textSecondary,
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.highlighted,
    required this.hasMeeting,
  });

  final int? day;
  final bool highlighted;
  final bool hasMeeting;

  @override
  Widget build(BuildContext context) {
    if (day == null) {
      return const SizedBox(
        height: 36,
        child: Center(child: Text('', style: TextStyle(fontSize: 12))),
      );
    }

    final isToday = highlighted;
    final textColor = isToday
        ? MatchmakingDashboardColors.white
        : MatchmakingDashboardColors.textPrimary;
    final bgColor = isToday ? MatchmakingDashboardColors.purple : null;

    return Container(
      height: 36,
      decoration: BoxDecoration(
        shape: isToday ? BoxShape.circle : BoxShape.rectangle,
        color: bgColor,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            MatchmakingDashboardTextStyles.fa(day!),
            style: TextStyle(
              fontFamily: MatchmakingDashboardTextStyles.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 1),
          if (hasMeeting)
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: MatchmakingDashboardColors.purple,
              ),
            )
          else
            const SizedBox(height: 4),
        ],
      ),
    );
  }
}
