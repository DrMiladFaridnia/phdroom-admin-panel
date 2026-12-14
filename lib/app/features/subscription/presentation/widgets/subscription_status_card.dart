// lib/app/features/subscription/presentation/widgets/subscription_status_card.dart
//
// کارت یک اشتراک: نام پلن، وضعیت، روزهای باقی‌مانده و نوار پیشرفت دوره.
// داده خام از GET /subscriptions/my/ می‌آید؛ UI فقط درصد سپری‌شده را حساب می‌کند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_primitives.dart';

/// برچسب فارسی وضعیت — همان واژگان صفحه قبلی.
String subStatusLabel(String status) => switch (status) {
      'ACTIVE' => 'فعال',
      'TRIAL' => 'آزمایشی',
      'GRACE' => 'مهلت تمدید',
      'EXPIRED' => 'منقضی',
      'CANCELLED' => 'لغو شده',
      'PENDING' => 'در انتظار',
      _ => status,
    };

Color subStatusColor(BuildContext context, String status) => switch (status) {
      'ACTIVE' || 'TRIAL' || 'GRACE' => SubColors.success(context),
      'PENDING' => SubColors.warning(context),
      _ => SubColors.danger(context),
    };

/// سهم سپری‌شده از دوره؛ بدون شروع/پایان معتبر → صفر.
double subElapsedPercent(SubscriptionModel s) {
  final start = s.startsAt;
  final end = s.endsAt;
  if (start == null || end == null || !end.isAfter(start)) return 0;
  final now = DateTime.now();
  if (!now.isAfter(start)) return 0;
  if (!now.isBefore(end)) return 1;
  final total = end.difference(start).inSeconds;
  if (total <= 0) return 0;
  return now.difference(start).inSeconds / total;
}

/// کارت یک اشتراک.
class SubscriptionStatusCard extends StatelessWidget {
  const SubscriptionStatusCard({
    super.key,
    required this.subscription,
    this.onRenew,
    this.onUpgrade,
  });

  final SubscriptionModel subscription;
  final VoidCallback? onRenew;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    final tier = _TierBlock(subscription: subscription);
    final expiry = _ExpiryBlock(subscription: subscription);
    final remaining = _RemainingBlock(
        subscription: subscription, elapsed: subElapsedPercent(subscription));

    final hasActions = onRenew != null || onUpgrade != null;
    final actions = !hasActions
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              children: [
                if (onRenew != null) ...[
                  Expanded(
                    child: _SmallButton(
                      label: 'تمدید',
                      icon: Icons.refresh_rounded,
                      onTap: onRenew!,
                    ),
                  ),
                  if (onUpgrade != null) const SizedBox(width: 10),
                ],
                if (onUpgrade != null)
                  Expanded(
                    child: _SmallButton(
                      label: 'ارتقا',
                      icon: Icons.workspace_premium_rounded,
                      filled: true,
                      onTap: onUpgrade!,
                    ),
                  ),
              ],
            ),
          );

    return SubCard(
      padding: const EdgeInsets.all(SubSizes.cardPadding),
      child: subIsCompact(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tier,
                const _BlockGap(vertical: true),
                expiry,
                const _BlockGap(vertical: true),
                remaining,
                actions,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 3, child: tier),
                    const _BlockGap(),
                    Expanded(flex: 2, child: expiry),
                    const _BlockGap(),
                    Expanded(flex: 3, child: remaining),
                  ],
                ),
                actions,
              ],
            ),
    );
  }
}

/// فاصله و خط جداکننده میان بلاک‌ها.
class _BlockGap extends StatelessWidget {
  const _BlockGap({this.vertical = false});

  final bool vertical;

  @override
  Widget build(BuildContext context) {
    if (vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 14),
          Container(height: 1, color: SubColors.divider(context)),
          const SizedBox(height: 14),
        ],
      );
    }
    return Row(
      children: [
        const SizedBox(width: 14),
        SizedBox(
          height: SubSizes.statusCircle,
          child: VerticalDivider(
            width: 1,
            thickness: 1,
            color: SubColors.divider(context),
          ),
        ),
        const SizedBox(width: 14),
      ],
    );
  }
}

class _TierBlock extends StatelessWidget {
  const _TierBlock({required this.subscription});

  final SubscriptionModel subscription;

  @override
  Widget build(BuildContext context) {
    final name = Text(
      subscription.planTitle.isEmpty ? 'اشتراک' : subscription.planTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: SubText.tierName(context),
    );
    final pill = SubPill(
      label: subStatusLabel(subscription.status),
      color: subStatusColor(context, subscription.status),
      height: 22,
    );

    return Row(
      children: [
        SubMedallion(
          size: SubSizes.statusCircle * .72,
          icon: Icons.workspace_premium_rounded,
          iconColor: SubColors.warning(context),
        ),
        const SizedBox(width: 12),
        Expanded(
          // در طرح مرجع بج کنار نام است؛ در عرض کم زیرش می‌رود.
          child: subIsCompact(context)
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, const SizedBox(height: 6), pill],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(child: name),
                    const SizedBox(width: 8),
                    pill,
                  ],
                ),
        ),
      ],
    );
  }
}

class _ExpiryBlock extends StatelessWidget {
  const _ExpiryBlock({required this.subscription});

  final SubscriptionModel subscription;

  @override
  Widget build(BuildContext context) {
    final s = subscription;
    final days = s.remainingDays;
    final daysLabel = days == null
        ? 'بدون محدودیت زمانی'
        : days <= 0
            ? 'دوره به پایان رسیده'
            : '${days.toPersian} روز باقی‌مانده';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_month_outlined,
                size: 20, color: SubColors.ink(context)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                daysLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SubText.cardTitle(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.endsAt != null
              ? 'پایان: ${DateHelper.toPersianDateShort(s.endsAt!)}'
              : 'پایان: —',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SubText.body(context),
        ),
        const SizedBox(height: 2),
        Text(
          'تمدید خودکار: ${s.autoRenew ? 'روشن' : 'خاموش'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SubText.body(context),
        ),
      ],
    );
  }
}

class _RemainingBlock extends StatelessWidget {
  const _RemainingBlock({required this.subscription, required this.elapsed});

  final SubscriptionModel subscription;
  final double elapsed;

  @override
  Widget build(BuildContext context) {
    final percent = (elapsed * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اعتبار باقی‌مانده اشتراک',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: SubText.cardTitle(context),
        ),
        const SizedBox(height: 4),
        Text(
          '${percent.toPersian}٪ از دوره گذشته است',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: SubText.body(context),
        ),
        const SizedBox(height: 10),
        SubProgressBar(value: elapsed, height: SubSizes.progressHeight),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final accent = SubColors.accent(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SubSizes.buttonRadius),
      child: Ink(
        height: 44,
        decoration: BoxDecoration(
          color: filled ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(SubSizes.buttonRadius),
          border: Border.all(color: accent, width: filled ? 0 : 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: filled ? Colors.white : accent),
            const SizedBox(width: 7),
            Text(
              label,
              style: subTs(
                  13.5, FontWeight.w600, filled ? Colors.white : accent),
            ),
          ],
        ),
      ),
    );
  }
}
