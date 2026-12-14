// lib/app/pages/dashboard/pages/_matchmaking_dashboard/matchmaking_dashboard_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/core/helpers/responsive/responsive_value_helper.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_components.dart';

class MatchmakingDashboardView extends StatelessWidget {
  const MatchmakingDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    const sections = <Widget>[
      RepaintBoundary(child: KpiRow()),
      SizedBox(height: MatchmakingDashboardSpacing.gap),
      RepaintBoundary(
        child: _MainGrid(
          cards: [
            MeetingsCalendarCard(),
            PerformanceChartCard(),
            TasksCard(),
          ],
        ),
      ),
      SizedBox(height: MatchmakingDashboardSpacing.gap),
      RepaintBoundary(
        child: _MainGrid(
          cards: [
            TodayScheduleCard(),
            SuccessRateCard(),
            RecentReferralsCard(),
          ],
        ),
      ),
    ];
    final hPad = responsiveValue<double>(
      context,
      xs: 16,
      md: 20,
      lg: 24,
    );
    final vPad = responsiveValue<double>(context, xs: 16, md: 20, lg: 24);
    return Scaffold(
      backgroundColor: MatchmakingDashboardColors.pageBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1600),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: hPad,
                    vertical: vPad,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => sections[index],
                      childCount: sections.length,
                      addAutomaticKeepAlives: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// آرایه‌ای از سه کارت اصلی که در دسکتاپ سه‌ستونه،
/// در تبلت دوستونه (کارت سوم تمام‌عرض) و در موبایل تک‌ستونه نمایش داده می‌شوند.
class _MainGrid extends StatelessWidget {
  const _MainGrid({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    assert(cards.length == 3, '_MainGrid expects exactly 3 cards.');

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const gap = MatchmakingDashboardSpacing.gap;

        if (width >= 960) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < cards.length; i++)
                Expanded(
                  flex: 1,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: i == cards.length - 1 ? 0 : gap,
                    ),
                    child: SizedBox(
                      height: width >= 1280 ? 478 : 490,
                      child: cards[i],
                    ),
                  ),
                ),
            ],
          );
        }

        if (width >= 680) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: gap),
                      child: SizedBox(height: 490, child: cards[0]),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: SizedBox(height: 490, child: cards[1]),
                  ),
                ],
              ),
              const SizedBox(height: gap),
              SizedBox(height: 460, child: cards[2]),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              SizedBox(height: 460, child: cards[i]),
              if (i != cards.length - 1) const SizedBox(height: gap),
            ],
          ],
        );
      },
    );
  }
}
