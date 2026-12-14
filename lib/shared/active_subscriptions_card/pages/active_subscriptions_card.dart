// lib/app/pages/customer/active_subscriptions_card.dart
//
// گذرنامهٔ «اشتراک من» — شکل بلیطی حفظ شده؛ رنگ فقط از پالت تم
// (membershipPass / onMembershipPass / primary).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_usage_details_dialog.dart';

TextStyle _ts(double size, FontWeight w, Color c, {double? height}) => TextStyle(
      fontFamily: AppTypeScale.family,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

class ActiveSubscriptionsCard extends StatelessWidget {
  const ActiveSubscriptionsCard({
    super.key,
    required this.subjects,
    required this.isCompact,
    required this.onUsageTap,
  });

  final List<SubscriptionModel> subjects;
  final bool isCompact;
  final void Function(SubscriptionModel? subscription) onUsageTap;

  @override
  Widget build(BuildContext context) {
    final pass = context.membershipPass;
    final onPass = context.onMembershipPass;
    final muted = context.membershipPassMuted;

    return ClipPath(
      clipper: _PassPerforationClipper(),
      child: ColoredBox(
        color: pass,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 22,
                isCompact ? 16 : 20,
                isCompact ? 16 : 22,
                12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'گذرنامه عضویت',
                          style: _ts(
                            AppTypeScale.caption,
                            FontWeight.w600,
                            muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'اشتراک من',
                          style: _ts(
                            isCompact
                                ? AppTypeScale.sectionHeader
                                : AppTypeScale.pageTitle,
                            FontWeight.w800,
                            onPass,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: onPass.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      NumberHelper.toPersian(subjects.length),
                      style: _ts(
                        AppTypeScale.cardTitle,
                        FontWeight.w800,
                        onPass,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              color: onPass.withValues(alpha: 0.12),
            ),
            for (final s in subjects)
              _PassRow(
                subscription: s,
                isCompact: isCompact,
                onTap: () => onUsageTap(s),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 14 : 18,
                8,
                isCompact ? 14 : 18,
                isCompact ? 14 : 18,
              ),
              child: Material(
                color: context.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => onUsageTap(null),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: isCompact ? 14 : 16,
                      horizontal: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.analytics_outlined,
                          color: context.primary500,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'جزئیات استفاده اشتراک و افزونه‌ها',
                            style: _ts(
                              isCompact
                                  ? AppTypeScale.body
                                  : AppTypeScale.price,
                              FontWeight.w700,
                              context.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.north_west_rounded,
                          color: context.primary500,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassRow extends StatelessWidget {
  const _PassRow({
    required this.subscription,
    required this.isCompact,
    required this.onTap,
  });

  final SubscriptionModel subscription;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = subscription;
    final isAddon = s.parentSubscription != null;
    final days = s.remainingDays;
    final expiry = s.endsAt != null
        ? DateHelper.toPersianDateShort(s.endsAt!)
        : 'بدون محدودیت';
    final onPass = context.onMembershipPass;
    final muted = context.membershipPassMuted;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 16 : 22,
          vertical: isCompact ? 12 : 14,
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: isCompact ? 36 : 42,
              decoration: BoxDecoration(
                color: onPass,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.planTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(
                      isCompact ? AppTypeScale.body : AppTypeScale.price,
                      FontWeight.w700,
                      onPass,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${isAddon ? 'افزونه' : 'اشتراک اصلی'}  ·  تا $expiry'
                    '${days == null ? '' : '  ·  ${NumberHelper.toPersian(days)} روز'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(AppTypeScale.caption, FontWeight.w500, muted),
                  ),
                ],
              ),
            ),
            MobileStatusBadge(status: s.status),
          ],
        ),
      ),
    );
  }
}

class _PassPerforationClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(16),
        ),
      );
    final holes = Path();
    for (double y = 52; y < size.height - 36; y += 16) {
      holes.addOval(Rect.fromCircle(center: Offset(0, y), radius: 6));
      holes.addOval(Rect.fromCircle(center: Offset(size.width, y), radius: 6));
    }
    return Path.combine(PathOperation.difference, base, holes);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

Future<void> showActiveSubscriptionsDialog(BuildContext context) async {
  final sub = context.read<SubscriptionProvider>();
  if (!sub.state.loaded) {
    await sub.load();
  }
  if (!context.mounted) return;

  final subjects = sub.activeSubjects;
  if (subjects.isEmpty) {
    ToastService().showInfoGlobal(
      sub.state.error.isNotEmpty
          ? sub.state.error
          : 'اشتراک یا افزونه فعالی ندارید.',
    );
    return;
  }

  await showMobileDialog(
    context,
    MobileDialogSheet.plain(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MDialogs.pageGap,
            4,
            MDialogs.pageGap,
            8,
          ),
          child: ActiveSubscriptionsCard(
            subjects: subjects,
            isCompact: true,
            onUsageTap: (s) =>
                showSubscriptionUsageDetailsDialog(context, subscription: s),
          ),
        ),
      ],
    ),
  );
}
