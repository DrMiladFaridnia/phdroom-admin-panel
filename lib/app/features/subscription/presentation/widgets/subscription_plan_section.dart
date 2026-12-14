// lib/app/features/subscription/presentation/widgets/subscription_plan_section.dart
//
// سرصفحه «انتخاب اشتراک» و کارت پلن‌ها.
// داده از GET /subscriptions/plans/ (PlansProvider) و وضعیت فعلی از my/.
// خرید/ارتقا از همان کیت مشترک صفحه قبلی انجام می‌شود — صفحه تازه نداریم.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/plan_details_sheet.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_primitives.dart';

/// رنگ هر کارت پلن — از تم فعال، به‌ترتیب رتبه.
List<Color> _tierColors(BuildContext context) => [
      SubColors.accent(context),
      SubColors.warning(context),
      SubColors.info(context),
      SubColors.success(context),
    ];

IconData _planIcon(PlanModel p) => switch (p.durationUnit) {
      'YEAR' => Icons.workspace_premium_rounded,
      'WEEK' => Icons.bolt_rounded,
      'DAY' => Icons.schedule_rounded,
      _ => Icons.card_membership_rounded,
    };

String _periodLabel(PlanModel p) {
  final unit = switch (p.durationUnit) {
    'DAY' => 'روزه',
    'WEEK' => 'هفته‌ای',
    'YEAR' => 'ساله',
    _ => 'ماهه',
  };
  return '${NumberHelper.toPersian(p.durationValue)} $unit';
}

/// سرصفحه بخش + کارت‌های پلن.
class SubscriptionPlanSection extends StatelessWidget {
  const SubscriptionPlanSection({
    super.key,
    required this.plans,
    required this.primary,
    required this.currentPlan,
    required this.onPlanTap,
  });

  final List<PlanModel> plans;
  final SubscriptionModel? primary;
  final PlanModel? currentPlan;
  final void Function(PlanModel plan, PlanCta cta) onPlanTap;

  @override
  Widget build(BuildContext context) {
    final compact = subIsCompact(context);
    final cardWidth = subPlanCardWidth(context);

    final cards = <Widget>[];
    for (var i = 0; i < plans.length; i++) {
      final plan = plans[i];
      final cta = resolvePlanCta(plan, primary, currentPlan);
      cards.add(_PlanCard(
        plan: plan,
        cta: cta,
        accent: _tierColors(context)[i % 4],
        onTap: () => onPlanTap(plan, cta),
      ));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('انتخاب اشتراک', style: SubText.sectionTitle(context)),
        const SizedBox(height: 16),
        if (compact)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, card) in cards.indexed) ...[
                if (i > 0) const SizedBox(height: SubSizes.planGap),
                card,
              ],
            ],
          )
        else
          // ارتفاع در ListView نامحدود است؛ stretch اینجا یعنی h=Infinity و کرش.
          // سه کارت در ردیف (عرض = subPlanCardWidth) و ردیف مرکزچین؛
          // یک یا دو کارت هم همین عرض را دارند و از وسط می‌ایستند.
          Wrap(
            alignment: WrapAlignment.center,
            spacing: SubSizes.planGap,
            runSpacing: SubSizes.planGap,
            children: [
              for (final card in cards)
                SizedBox(width: cardWidth, child: card),
            ],
          ),
      ],
    );
  }
}

/// یک کارت پلن.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.cta,
    required this.accent,
    required this.onTap,
  });

  final PlanModel plan;
  final PlanCta cta;
  final Color accent;
  final VoidCallback onTap;

  String get _buttonLabel => switch (cta) {
        PlanCta.current => 'اشتراک فعلی',
        PlanCta.upgrade => 'ارتقا',
        PlanCta.purchase => 'انتخاب ${plan.title}',
        PlanCta.locked => 'غیرقابل انتخاب',
      };

  @override
  Widget build(BuildContext context) {
    final enabled = cta != PlanCta.locked && cta != PlanCta.current;
    final filled = cta == PlanCta.upgrade || plan.isFeatured;

    final card = SubCard(
      color: plan.isFeatured ? accent.withValues(alpha: .07) : null,
      border: Border.all(
        color: plan.isFeatured
            ? accent.withValues(alpha: .6)
            : SubColors.divider(context),
        width: plan.isFeatured ? 1.5 : 1,
      ),
      padding: const EdgeInsets.all(SubSizes.cardPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SubText.planName(context),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      plan.description.trim().isEmpty
                          ? _periodLabel(plan)
                          : plan.description.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SubText.caption(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SubIconBubble(
                icon: _planIcon(plan),
                size: SubSizes.planBubble,
                color: accent,
                background: accent.withValues(alpha: .12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            faNumber(plan.price),
            maxLines: 1,
            textAlign: TextAlign.center,
            style: SubText.price(context).copyWith(color: accent),
          ),
          const SizedBox(height: 2),
          Text('تومان', textAlign: TextAlign.center, style: SubText.unit(context)),
          const SizedBox(height: 16),
          _PlanButton(
            label: _buttonLabel,
            accent: accent,
            filled: filled,
            enabled: enabled,
            onTap: onTap,
          ),
          const SizedBox(height: 10),
          Text(_periodLabel(plan),
              textAlign: TextAlign.center, style: SubText.caption(context)),
        ],
      ),
    );

    if (!plan.isFeatured) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        PositionedDirectional(
          top: -10,
          start: 14,
          child: SubPill(
            label: 'محبوب‌ترین',
            color: accent,
            filled: true,
            height: SubSizes.pillHeight,
          ),
        ),
      ],
    );
  }
}

/// دکمه هر کارت: پر برای ارتقا/ویژه، خط‌کشی برای بقیه.
class _PlanButton extends StatelessWidget {
  const _PlanButton({
    required this.label,
    required this.accent,
    required this.filled,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(SubSizes.buttonRadius);
    final textColor = !enabled
        ? SubColors.muted(context)
        : (filled ? Colors.white : accent);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: enabled ? onTap : null,
        child: Ink(
          height: SubSizes.planButtonHeight,
          decoration: BoxDecoration(
            color: !enabled
                ? SubColors.divider(context).withValues(alpha: .5)
                : (filled ? accent : SubColors.card(context)),
            borderRadius: radius,
            border: filled || !enabled
                ? null
                : Border.all(color: accent, width: 1.4),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: subTs(13.5, FontWeight.w700, textColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
