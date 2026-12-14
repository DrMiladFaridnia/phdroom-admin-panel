// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_recent_referrals_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_status_badge.dart';

SoftBadgeType _referralBadgeType(String kind) {
  switch (kind) {
    case 'success':
      return SoftBadgeType.success;
    case 'waiting':
      return SoftBadgeType.warning;
    default:
      return SoftBadgeType.danger;
  }
}

class RecentReferralsCard extends StatelessWidget {
  const RecentReferralsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final items = MatchmakingDashboardSampleData.recentReferrals;
    return DashboardCard(
      title: 'آخرین معرفی‌ها',
      icon: IconsaxPlusLinear.profile_2user,
      iconColor: MatchmakingDashboardColors.blue,
      trailing: TextButton(
        onPressed: () {},
        style: TextButton.styleFrom(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 4,
            vertical: 2,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          visualDensity: VisualDensity.compact,
        ),
        child: const Text(
          'مشاهده همه',
          style: TextStyle(
            fontFamily: MatchmakingDashboardTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: MatchmakingDashboardColors.purple,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _ReferralRow(data: items[i] as Map<String, dynamic>),
            if (i != items.length - 1)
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

class _ReferralRow extends StatelessWidget {
  const _ReferralRow({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final kind = data['type'] as String;
    final name = data['name'] as String;
    final partner = data['partner'] as String;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 13),
      child: Row(
        children: [
          _PairAvatars(primary: name, secondary: partner, kind: kind),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$name و $partner',
                  style: MatchmakingDashboardTextStyles.bodyStrong(13),
                ),
                const SizedBox(height: 4),
                Text(
                  '${data['meta']}   •   ${data['date']}',
                  style: MatchmakingDashboardTextStyles.body(12),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: DashboardStatusBadge(
              label: data['status'] as String,
              type: _referralBadgeType(kind),
            ),
          ),
        ],
      ),
    );
  }
}

/// دو پروفایل کنار هم (چون این دو نفر به هم معرفی شده‌اند)
class _PairAvatars extends StatelessWidget {
  const _PairAvatars({
    required this.primary,
    required this.secondary,
    required this.kind,
  });

  final String primary;
  final String secondary;
  final String kind;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 34,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 0,
            child: _MiniAvatar(
              initial: secondary.characters.first,
              kind: kind,
              size: 34,
            ),
          ),
          Positioned(
            right: 20,
            child: _MiniAvatar(
              initial: primary.characters.first,
              kind: kind,
              size: 34,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniAvatar extends StatelessWidget {
  const _MiniAvatar({
    required this.initial,
    required this.kind,
    this.size = 34,
  });

  final String initial;
  final String kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Map<String, Color> backgrounds = {
      'success': MatchmakingDashboardColors.soft(
        MatchmakingDashboardColors.green,
        alpha: 0.14,
      ),
      'waiting': MatchmakingDashboardColors.soft(
        MatchmakingDashboardColors.orange,
        alpha: 0.15,
      ),
      'fail': MatchmakingDashboardColors.soft(
        MatchmakingDashboardColors.red,
        alpha: 0.12,
      ),
    };
    final tint = backgrounds[kind] ?? MatchmakingDashboardColors.inputFill;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(tint, MatchmakingDashboardColors.white),
        border: Border.all(color: MatchmakingDashboardColors.white, width: 2),
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: MatchmakingDashboardTextStyles.fontFamily,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: MatchmakingDashboardColors.textPrimary,
        ),
      ),
    );
  }
}
