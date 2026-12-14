// lib/app/pages/matchmaking/views/marriage_dashboard_view.dart
//
// «داشبورد خانوادهٔ زوج» داخل شل ادمین (shell_route).
// بدون Scaffold تو در تو — شل خودش Scaffold دارد؛ بدنه فقط Material + اسکرول
// تا RenderBox بدون size و hit-test خراب نشود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/family_dashboard_shared.dart';

class MarriageDashboardView extends StatelessWidget {
  const MarriageDashboardView({super.key, required this.marriageId});

  /// شناسهٔ پروندهٔ زوج
  final int marriageId;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.scaffoldBackground,
      child: FamilyDashboardScope(
        marriageId: marriageId <= 0 ? null : marriageId,
        builder: (context, data) {
          if (data.isLoading) {
            return const Center(
              child: FamilyDashboardMessage(
                icon: Icons.hourglass_top_rounded,
                text: 'در حال بارگذاری اطلاعات خانواده…',
                busy: true,
              ),
            );
          }
          final detail = data.detail;
          if (detail == null) {
            return Center(
              child: FamilyDashboardMessage(
                icon: Icons.error_outline_rounded,
                text: data.error ?? 'اطلاعات این پرونده در دسترس نیست.',
                onRetry: data.retry,
              ),
            );
          }
          return _MarriageDashboardBody(detail: detail);
        },
      ),
    );
  }
}

class _MarriageDashboardBody extends StatelessWidget {
  const _MarriageDashboardBody({required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final double viewport = MediaQuery.sizeOf(context).width;
    final bool isMobile = viewport < 720;
    final bool wide = viewport >= 1080;

    final historyColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: familyDashboardHistorySections(context, detail),
    );

    final sideColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImportantFamilyCard(detail: detail, compact: isMobile),
        const SizedBox(height: 16),
        FamilyStatsCard(detail: detail),
      ],
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1536),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CoupleHeroCard(
                        detail: detail,
                        height: isMobile ? 240 : (wide ? 260 : 250),
                        avatarSize: isMobile ? 92 : 112,
                        avatarBorder: 4,
                        centerSize: isMobile ? 76 : 86,
                        radius: 18,
                        nameSize: 18,
                      ),
                      const SizedBox(height: 20),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 62, child: historyColumn),
                            const SizedBox(width: 18),
                            SizedBox(width: 340, child: sideColumn),
                          ],
                        )
                      else ...[
                        sideColumn,
                        const SizedBox(height: 16),
                        historyColumn,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
